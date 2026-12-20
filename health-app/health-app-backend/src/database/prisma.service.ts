import { Injectable, Logger, OnModuleInit, OnModuleDestroy } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';

@Injectable()
export class PrismaService extends PrismaClient implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(PrismaService.name);

  constructor() {
    super();

    this.$use(async (params, next) => {
      const maxRetries = 2;
      for (let attempt = 0; attempt <= maxRetries; attempt++) {
        try {
          return await next(params);
        } catch (error: any) {
          const code = error?.code;
          const message = String(error?.message || '');
          const isConnectionError =
            code === 'P1001' ||
            code === 'P1017' ||
            message.includes("Can't reach database server") ||
            message.includes('Server has closed the connection') ||
            message.includes('Connection terminated unexpectedly');

          if (!isConnectionError || attempt === maxRetries) {
            throw error;
          }

          this.logger.warn(
            `Database connection interrupted (${code || 'network'}), reconnecting (attempt ${attempt + 1}/${maxRetries})...`,
          );
          await new Promise((resolve) => setTimeout(resolve, 600 * (attempt + 1)));
          try {
            await this.$disconnect();
          } catch {
            // Ignore disconnect errors on a stale socket
          }
          await this.$connect();
        }
      }
    });
  }

  async onModuleInit() {
    try {
      await this.$connect();
      console.log('✅ Connected to PostgreSQL database');
    } catch (error: any) {
      console.warn('⚠️ Could not connect to PostgreSQL on startup:', error?.message || error);
    }
  }

  async onModuleDestroy() {
    await this.$disconnect();
  }
}
