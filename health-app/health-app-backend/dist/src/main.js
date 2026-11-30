"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const core_1 = require("@nestjs/core");
const common_1 = require("@nestjs/common");
const swagger_1 = require("@nestjs/swagger");
const config_1 = require("@nestjs/config");
const helmet_1 = require("helmet");
const compression = require("compression");
const app_module_1 = require("./app.module");
const response_interceptor_1 = require("./common/interceptors/response.interceptor");
const http_exception_filter_1 = require("./common/filters/http-exception.filter");
async function bootstrap() {
    const app = await core_1.NestFactory.create(app_module_1.AppModule);
    const configService = app.get(config_1.ConfigService);
    app.use((0, helmet_1.default)({
        crossOriginResourcePolicy: false,
        crossOriginOpenerPolicy: false,
    }));
    app.use(compression());
    app.enableCors({
        origin: true,
        methods: 'GET,HEAD,PUT,PATCH,POST,DELETE,OPTIONS',
        credentials: true,
        allowedHeaders: 'Content-Type, Authorization, Idempotency-Key, Accept, X-Requested-With, Origin',
    });
    app.setGlobalPrefix('api');
    app.enableVersioning({
        type: common_1.VersioningType.URI,
        defaultVersion: '1',
    });
    app.useGlobalPipes(new common_1.ValidationPipe({
        whitelist: true,
        transform: true,
        forbidNonWhitelisted: true,
        transformOptions: { enableImplicitConversion: true },
    }));
    app.useGlobalInterceptors(new response_interceptor_1.ResponseInterceptor());
    app.useGlobalFilters(new http_exception_filter_1.AllExceptionsFilter());
    const config = new swagger_1.DocumentBuilder()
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
    const document = swagger_1.SwaggerModule.createDocument(app, config);
    swagger_1.SwaggerModule.setup('api/docs', app, document);
    const port = configService.get('PORT', 3000);
    await app.listen(port, '0.0.0.0');
    console.log(`🚀 Health App API running on: http://localhost:${port}/api/v1 (and http://10.78.42.163:${port}/api/v1)`);
    console.log(`📚 Swagger Docs available at: http://localhost:${port}/api/docs`);
}
bootstrap();
//# sourceMappingURL=main.js.map