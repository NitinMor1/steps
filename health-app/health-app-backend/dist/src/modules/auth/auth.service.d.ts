import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../../database/prisma.service';
import { RegisterDto } from './dto/register.dto';
import { LoginDto } from './dto/login.dto';
import { GoogleAuthDto } from './dto/google-auth.dto';
export declare class AuthService {
    private prisma;
    private jwtService;
    private configService;
    private readonly logger;
    private googleClient;
    constructor(prisma: PrismaService, jwtService: JwtService, configService: ConfigService);
    register(dto: RegisterDto): Promise<{
        guestId: string;
        accessToken: string;
        refreshToken: string;
        tokenType: string;
        user: {
            id: string;
            email: string;
            name: string;
        };
    }>;
    login(dto: LoginDto): Promise<{
        accessToken: string;
        refreshToken: string;
        tokenType: string;
        user: {
            id: string;
            email: string;
            name: string;
            avatarUrl: string;
        };
        profile: {
            id: string;
            name: string;
            createdAt: Date;
            title: string;
            updatedAt: Date;
            dob: Date | null;
            heightCm: number | null;
            currentWeightKg: number | null;
            targetWeightKg: number | null;
            activityLevel: string | null;
            waistCm: number | null;
            bodyFatPercent: number | null;
            gender: string | null;
            avatarUrl: string | null;
            profileFrame: string;
            userId: string;
        };
        onboardingCompleted: boolean;
    }>;
    googleAuth(dto: GoogleAuthDto): Promise<{
        guestId: string;
        accessToken: string;
        refreshToken: string;
        tokenType: string;
        user: {
            id: string;
            email: string;
            name: any;
            avatarUrl: any;
        };
        profile: any;
        onboardingCompleted: boolean;
    }>;
    refreshTokens(refreshToken: string): Promise<{
        accessToken: string;
        refreshToken: string;
        tokenType: string;
    }>;
    logout(refreshToken: string): Promise<{
        message: string;
    }>;
    private generateTokens;
}
