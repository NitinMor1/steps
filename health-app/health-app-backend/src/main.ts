import { NestFactory } from '@nestjs/core';
import { ValidationPipe, VersioningType } from '@nestjs/common';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import { ConfigService } from '@nestjs/config';
import helmet from 'helmet';
import * as compression from 'compression';
import { AppModule } from './app.module';
import { ResponseInterceptor } from './common/interceptors/response.interceptor';
import { AllExceptionsFilter } from './common/filters/http-exception.filter';

async function bootstrap() {
  const app = await NestFactory.create(AppModule);
  const configService = app.get(ConfigService);

  app.use(
    helmet({
      crossOriginResourcePolicy: false,
      crossOriginOpenerPolicy: false,
    }),
  );
  app.use(compression());
  app.enableCors({
    origin: true,
    methods: 'GET,HEAD,PUT,PATCH,POST,DELETE,OPTIONS',
    credentials: true,
    allowedHeaders: 'Content-Type, Authorization, Idempotency-Key, Accept, X-Requested-With, Origin',
  });

  app.setGlobalPrefix('api');
  app.enableVersioning({
    type: VersioningType.URI,
    defaultVersion: '1',
  });

  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      transform: true,
      forbidNonWhitelisted: true,
      transformOptions: { enableImplicitConversion: true },
    }),
  );

  app.useGlobalInterceptors(new ResponseInterceptor());
  app.useGlobalFilters(new AllExceptionsFilter());

  const config = new DocumentBuilder()
    .setTitle('Health & Wellness App API')
    .setDescription('Backend REST API for All-in-One Personal Health & Wellness Tracker')
    .setVersion('1.0')
    .addBearerAuth()
    .addTag('auth', 'Authentication and accounts')
    .addTag('users', 'User profiles and preferences')
    .addTag('dashboard', 'Today dashboard summary')
    .addTag('activity', 'Steps, distance and calories')
    .addTag('workouts', 'Workout sessions and history')
    .addTag('hydration', 'Water intake tracking')
    .addTag('sleep', 'Sleep sessions and trends')
    .addTag('nutrition', 'Food search and meal tracking')
    .addTag('weight', 'Weight and body measurements')
    .addTag('health', 'Platform health records sync')
    .addTag('goals', 'Personal fitness goals')
    .addTag('insights', 'Wellness score and analytics')
    .addTag('reminders', 'Smart notifications')
    .addTag('ai', 'AI health assistant')
    .addTag('challenges', 'Fitness challenges and leaderboards')
    .build();

  const document = SwaggerModule.createDocument(app, config);
  SwaggerModule.setup('api/docs', app, document);

  const port = configService.get<number>('PORT', 3000);
  await app.listen(port, '0.0.0.0');
  console.log(`🚀 Health App API running on: http://localhost:${port}/api/v1 (and http://10.78.42.163:${port}/api/v1)`);
  console.log(`📚 Swagger Docs available at: http://localhost:${port}/api/docs`);
}

bootstrap();
