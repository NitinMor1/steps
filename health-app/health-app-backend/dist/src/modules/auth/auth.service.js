"use strict";
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
var __metadata = (this && this.__metadata) || function (k, v) {
    if (typeof Reflect === "object" && typeof Reflect.metadata === "function") return Reflect.metadata(k, v);
};
var AuthService_1;
Object.defineProperty(exports, "__esModule", { value: true });
exports.AuthService = void 0;
const common_1 = require("@nestjs/common");
const jwt_1 = require("@nestjs/jwt");
const config_1 = require("@nestjs/config");
const prisma_service_1 = require("../../database/prisma.service");
const bcrypt = require("bcrypt");
const crypto_1 = require("crypto");
const google_auth_library_1 = require("google-auth-library");
let AuthService = AuthService_1 = class AuthService {
    constructor(prisma, jwtService, configService) {
        this.prisma = prisma;
        this.jwtService = jwtService;
        this.configService = configService;
        this.logger = new common_1.Logger(AuthService_1.name);
        const googleClientId = this.configService.get('GOOGLE_CLIENT_ID');
        this.googleClient = new google_auth_library_1.OAuth2Client(googleClientId);
    }
    async register(dto) {
        const existing = await this.prisma.user.findUnique({ where: { email: dto.email } });
        if (existing)
            throw new common_1.ConflictException('Email already registered');
        const passwordHash = await bcrypt.hash(dto.password, 12);
        const user = await this.prisma.user.create({
            data: {
                email: dto.email,
                passwordHash,
                profile: { create: { name: dto.name } },
                preferences: { create: {} },
            },
        });
        const tokens = await this.generateTokens(user.id, user.email);
        return {
            user: { id: user.id, email: user.email, name: dto.name },
            ...tokens,
            guestId: dto.guestId,
        };
    }
    async login(dto) {
        const user = await this.prisma.user.findUnique({
            where: { email: dto.email },
            include: { profile: true },
        });
        if (!user || !user.passwordHash)
            throw new common_1.UnauthorizedException('Invalid email or password');
        const valid = await bcrypt.compare(dto.password, user.passwordHash);
        if (!valid)
            throw new common_1.UnauthorizedException('Invalid email or password');
        const tokens = await this.generateTokens(user.id, user.email);
        const onboardingCompleted = Boolean(user.profile?.gender && user.profile?.heightCm && user.profile?.dob);
        return {
            user: {
                id: user.id,
                email: user.email,
                name: user.profile?.name ?? user.email,
                avatarUrl: user.profile?.avatarUrl ?? null,
            },
            profile: user.profile ?? null,
            onboardingCompleted,
            ...tokens,
        };
    }
    async googleAuth(dto) {
        this.logger.log(`📥 Received Google Auth request (guestId: ${dto.guestId || 'none'})`);
        const googleClientId = this.configService.get('GOOGLE_CLIENT_ID');
        let googleId;
        let email;
        let name = 'Google User';
        let picture = null;
        if (googleClientId) {
            try {
                this.logger.log(`Verifying Google ID token against audience: ${googleClientId}`);
                const ticket = await this.googleClient.verifyIdToken({
                    idToken: dto.idToken,
                    audience: googleClientId,
                });
                const payload = ticket.getPayload();
                if (!payload || !payload.sub || !payload.email) {
                    throw new common_1.UnauthorizedException('Invalid Google token payload');
                }
                googleId = payload.sub;
                email = payload.email;
                name = payload.name || name;
                picture = payload.picture || null;
                this.logger.log(`✅ Google token verified for user: ${email} (${googleId})`);
            }
            catch (err) {
                this.logger.error(`❌ Google token verification failed: ${err.message}`);
                throw new common_1.UnauthorizedException('Google token verification failed');
            }
        }
        else {
            this.logger.warn('⚠️ GOOGLE_CLIENT_ID not set; using development fallback for Google token');
            googleId = `google_dev_${dto.idToken.substring(0, 10)}`;
            email = `dev_${googleId}@gmail.com`;
        }
        let user = await this.prisma.user.findFirst({
            where: { authAccounts: { some: { provider: 'GOOGLE', providerUserId: googleId } } },
            include: { profile: true },
        });
        if (!user) {
            const byEmail = await this.prisma.user.findUnique({
                where: { email },
                include: { profile: true },
            });
            if (byEmail) {
                await this.prisma.authAccount.upsert({
                    where: { provider_providerUserId: { provider: 'GOOGLE', providerUserId: googleId } },
                    update: { userId: byEmail.id },
                    create: { userId: byEmail.id, provider: 'GOOGLE', providerUserId: googleId },
                });
                user = byEmail;
            }
            else {
                user = await this.prisma.user.create({
                    data: {
                        email,
                        isVerified: true,
                        authAccounts: { create: { provider: 'GOOGLE', providerUserId: googleId } },
                        profile: { create: { name: name ?? 'Google User', avatarUrl: picture } },
                        preferences: { create: {} },
                    },
                    include: { profile: true },
                });
            }
        }
        const tokens = await this.generateTokens(user.id, user.email);
        const profile = user.profile ?? null;
        const onboardingCompleted = Boolean(profile?.gender && profile?.heightCm && profile?.dob);
        return {
            user: {
                id: user.id,
                email: user.email,
                name: profile?.name ?? name,
                avatarUrl: profile?.avatarUrl ?? picture,
            },
            profile,
            onboardingCompleted,
            ...tokens,
            guestId: dto.guestId,
        };
    }
    async refreshTokens(refreshToken) {
        const stored = await this.prisma.refreshToken.findUnique({
            where: { token: refreshToken },
            include: { user: { select: { email: true, isActive: true } } },
        });
        if (!stored || stored.isRevoked || stored.expiresAt < new Date() || !stored.user?.isActive) {
            throw new common_1.UnauthorizedException('Invalid or expired refresh token');
        }
        const revoked = await this.prisma.refreshToken.updateMany({
            where: { id: stored.id, isRevoked: false },
            data: { isRevoked: true },
        });
        if (revoked.count === 0) {
            throw new common_1.UnauthorizedException('Refresh token already used');
        }
        return this.generateTokens(stored.userId, stored.user.email);
    }
    async logout(refreshToken) {
        await this.prisma.refreshToken.updateMany({
            where: { token: refreshToken },
            data: { isRevoked: true },
        });
        return { message: 'Logged out successfully' };
    }
    async generateTokens(userId, email) {
        const accessToken = this.jwtService.sign({ sub: userId, email, jti: (0, crypto_1.randomUUID)() }, {
            secret: this.configService.get('JWT_ACCESS_SECRET', 'default_jwt_secret_key_123'),
            expiresIn: this.configService.get('JWT_ACCESS_EXPIRES_IN', '15m'),
        });
        const refreshToken = this.jwtService.sign({ sub: userId, email, jti: (0, crypto_1.randomUUID)() }, {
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
};
exports.AuthService = AuthService;
exports.AuthService = AuthService = AuthService_1 = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService,
        jwt_1.JwtService,
        config_1.ConfigService])
], AuthService);
//# sourceMappingURL=auth.service.js.map