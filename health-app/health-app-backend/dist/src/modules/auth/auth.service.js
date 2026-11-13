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
Object.defineProperty(exports, "__esModule", { value: true });
exports.AuthService = void 0;
const common_1 = require("@nestjs/common");
const jwt_1 = require("@nestjs/jwt");
const config_1 = require("@nestjs/config");
const prisma_service_1 = require("../../database/prisma.service");
const bcrypt = require("bcrypt");
let AuthService = class AuthService {
    constructor(prisma, jwtService, configService) {
        this.prisma = prisma;
        this.jwtService = jwtService;
        this.configService = configService;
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
        const user = await this.prisma.user.findUnique({ where: { email: dto.email } });
        if (!user || !user.passwordHash)
            throw new common_1.UnauthorizedException('Invalid email or password');
        const valid = await bcrypt.compare(dto.password, user.passwordHash);
        if (!valid)
            throw new common_1.UnauthorizedException('Invalid email or password');
        const tokens = await this.generateTokens(user.id, user.email);
        return { user: { id: user.id, email: user.email }, ...tokens };
    }
    async googleAuth(dto) {
        const googleId = `google_stub_${dto.idToken.substring(0, 10)}`;
        const email = `stub_${googleId}@gmail.com`;
        const name = 'Google User';
        const picture = null;
        let user = await this.prisma.user.findFirst({
            where: { authAccounts: { some: { provider: 'GOOGLE', providerUserId: googleId } } },
            include: { profile: true },
        });
        if (!user) {
            const byEmail = await this.prisma.user.findUnique({ where: { email } });
            if (byEmail) {
                await this.prisma.authAccount.create({
                    data: { userId: byEmail.id, provider: 'GOOGLE', providerUserId: googleId },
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
        return {
            user: {
                id: user.id,
                email: user.email,
                name: user.profile?.name ?? name,
                avatarUrl: user.profile?.avatarUrl ?? picture,
            },
            ...tokens,
            guestId: dto.guestId,
        };
    }
    async refreshTokens(refreshToken) {
        const stored = await this.prisma.refreshToken.findUnique({ where: { token: refreshToken } });
        if (!stored || stored.isRevoked || stored.expiresAt < new Date()) {
            throw new common_1.UnauthorizedException('Invalid or expired refresh token');
        }
        await this.prisma.refreshToken.update({ where: { id: stored.id }, data: { isRevoked: true } });
        return this.generateTokens(stored.userId, null);
    }
    async logout(refreshToken) {
        await this.prisma.refreshToken.updateMany({
            where: { token: refreshToken },
            data: { isRevoked: true },
        });
        return { message: 'Logged out successfully' };
    }
    async generateTokens(userId, email) {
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
};
exports.AuthService = AuthService;
exports.AuthService = AuthService = __decorate([
    (0, common_1.Injectable)(),
    __metadata("design:paramtypes", [prisma_service_1.PrismaService,
        jwt_1.JwtService,
        config_1.ConfigService])
], AuthService);
//# sourceMappingURL=auth.service.js.map