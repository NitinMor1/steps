import { Injectable, UnauthorizedException, ConflictException, Logger } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../../database/prisma.service';
import * as bcrypt from 'bcrypt';
import { OAuth2Client } from 'google-auth-library';
import { RegisterDto } from './dto/register.dto';
import { LoginDto } from './dto/login.dto';
import { GoogleAuthDto } from './dto/google-auth.dto';

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);
  private googleClient: OAuth2Client;

  constructor(
    private prisma: PrismaService,
    private jwtService: JwtService,
    private configService: ConfigService,
  ) {
    const googleClientId = this.configService.get<string>('GOOGLE_CLIENT_ID');
    this.googleClient = new OAuth2Client(googleClientId);
  }

  // ── Email Registration ──────────────────────────────────────────────────
  async register(dto: RegisterDto) {
    const existing = await this.prisma.user.findUnique({ where: { email: dto.email } });
    if (existing) throw new ConflictException('Email already registered');

    const passwordHash = await bcrypt.hash(dto.password, 12);
    const user = await this.prisma.user.create({
      data: {
        email: dto.email,
        passwordHash,
        profile: { create: { name: dto.name } },
        preferences: { create: {} },
      },
    });

    // If upgrading from guest, note the guestId for future local data migration
    // (The mobile app will POST local data to a /sync/guest endpoint after getting tokens)
    const tokens = await this.generateTokens(user.id, user.email);
    return {
      user: { id: user.id, email: user.email, name: dto.name },
      ...tokens,
      guestId: dto.guestId, // echo back so client knows migration is expected
    };
  }

  // ── Email Login ─────────────────────────────────────────────────────────
  async login(dto: LoginDto) {
    const user = await this.prisma.user.findUnique({ where: { email: dto.email } });
    if (!user || !user.passwordHash) throw new UnauthorizedException('Invalid email or password');

    const valid = await bcrypt.compare(dto.password, user.passwordHash);
    if (!valid) throw new UnauthorizedException('Invalid email or password');

    const tokens = await this.generateTokens(user.id, user.email);
    return { user: { id: user.id, email: user.email }, ...tokens };
  }

  // ── Google Sign-In / Sign-Up ────────────────────────────────────────────
  async googleAuth(dto: GoogleAuthDto) {
    this.logger.log(`📥 Received Google Auth request (guestId: ${dto.guestId || 'none'})`);
    const googleClientId = this.configService.get<string>('GOOGLE_CLIENT_ID');
    let googleId: string;
    let email: string;
    let name: string = 'Google User';
    let picture: string | null = null;

    if (googleClientId) {
      try {
        this.logger.log(`Verifying Google ID token against audience: ${googleClientId}`);
        const ticket = await this.googleClient.verifyIdToken({
          idToken: dto.idToken,
          audience: googleClientId,
        });
        const payload = ticket.getPayload();
        if (!payload || !payload.sub || !payload.email) {
          throw new UnauthorizedException('Invalid Google token payload');
        }
        googleId = payload.sub;
        email = payload.email;
        name = payload.name || name;
        picture = payload.picture || null;
        this.logger.log(`✅ Google token verified for user: ${email} (${googleId})`);
      } catch (err) {
        this.logger.error(`❌ Google token verification failed: ${err.message}`);
        throw new UnauthorizedException('Google token verification failed');
      }
    } else {
      // Fallback for local testing if GOOGLE_CLIENT_ID is not configured yet
      this.logger.warn('⚠️ GOOGLE_CLIENT_ID not set; using development fallback for Google token');
      googleId = `google_dev_${dto.idToken.substring(0, 10)}`;
      email = `dev_${googleId}@gmail.com`;
    }

    // 2. Find or create user
    let user = await this.prisma.user.findFirst({
      where: { authAccounts: { some: { provider: 'GOOGLE', providerUserId: googleId } } },
      include: { profile: true },
    });

    if (!user) {
      // Check if email exists (linking accounts)
      const byEmail = await this.prisma.user.findUnique({
        where: { email },
        include: { profile: true },
      });
      if (byEmail) {
        // Link Google account to existing email account safely
        await this.prisma.authAccount.upsert({
          where: { provider_providerUserId: { provider: 'GOOGLE', providerUserId: googleId } },
          update: { userId: byEmail.id },
          create: { userId: byEmail.id, provider: 'GOOGLE', providerUserId: googleId },
        });
        user = byEmail as any;
      } else {
        // Brand new user via Google
        user = await this.prisma.user.create({
          data: {
            email,
            isVerified: true, // Google email is verified
            authAccounts: { create: { provider: 'GOOGLE', providerUserId: googleId } },
            profile: { create: { name: name ?? 'Google User', avatarUrl: picture } },
            preferences: { create: {} },
          },
          include: { profile: true },
        }) as any;
      }
    }

    const tokens = await this.generateTokens(user.id, user.email);
    return {
      user: {
        id: user.id,
        email: user.email,
        name: (user as any).profile?.name ?? name,
        avatarUrl: (user as any).profile?.avatarUrl ?? picture,
      },
      ...tokens,
      guestId: dto.guestId,
    };
  }

  // ── Token refresh ───────────────────────────────────────────────────────
  async refreshTokens(refreshToken: string) {
    const stored = await this.prisma.refreshToken.findUnique({ where: { token: refreshToken } });
    if (!stored || stored.isRevoked || stored.expiresAt < new Date()) {
      throw new UnauthorizedException('Invalid or expired refresh token');
    }
    await this.prisma.refreshToken.update({ where: { id: stored.id }, data: { isRevoked: true } });
    return this.generateTokens(stored.userId, null);
  }

  // ── Logout ──────────────────────────────────────────────────────────────
  async logout(refreshToken: string) {
    await this.prisma.refreshToken.updateMany({
      where: { token: refreshToken },
      data: { isRevoked: true },
    });
    return { message: 'Logged out successfully' };
  }

  // ── Token generation ────────────────────────────────────────────────────
  private async generateTokens(userId: string, email: string | null) {
    const payload = { sub: userId, email };
    const accessToken = this.jwtService.sign(payload, {
      secret: this.configService.get('JWT_ACCESS_SECRET', 'default_jwt_secret_key_123'),
      expiresIn: this.configService.get('JWT_ACCESS_EXPIRES_IN', '15m'),
    });

    const refreshToken = this.jwtService.sign(payload, {
      secret: this.configService.get('JWT_REFRESH_SECRET', 'default_jwt_refresh_key_123'),
      expiresIn: this.configService.get('JWT_REFRESH_EXPIRES_IN', '30d'),
    });

    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + 30);

    await this.prisma.refreshToken.create({
      data: { userId, token: refreshToken, expiresAt },
    });

    return { accessToken, refreshToken, tokenType: 'Bearer' };
  }
}
