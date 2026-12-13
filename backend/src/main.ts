import { ValidationPipe } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { NestFactory } from '@nestjs/core';
import { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import helmet from 'helmet';
import { AppModule } from './app.module';
import { AllExceptionsFilter } from './common/filters/all-exceptions.filter';
import { CamelCaseInterceptor } from './common/interceptors/camel-case.interceptor';
import { resolveLoggerLevels } from './common/logging';
import { trustProxyValue } from './common/trust-proxy';

async function bootstrap(): Promise<void> {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);
  const config = app.get(ConfigService);

  app.useLogger(resolveLoggerLevels(config.get<string>('LOG_LEVEL')));
  app.use(helmet());
  app.set('trust proxy', trustProxyValue(config.get<string>('TRUST_PROXY')));
  app.useBodyParser('json', {
    limit: config.get<string>('BODY_LIMIT') ?? '1mb',
  });
  app.useBodyParser('urlencoded', {
    limit: config.get<string>('BODY_LIMIT') ?? '1mb',
    extended: true,
  });

  const origins = (config.get<string>('CORS_ORIGINS') ?? '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);
  if (origins.length === 0) {
    throw new Error('CORS_ORIGINS must contain at least one allowed origin');
  }
  app.enableCors({ origin: origins, credentials: true });
  app.setGlobalPrefix(config.get<string>('API_PREFIX') ?? 'api/v1');
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
    }),
  );
  app.useGlobalFilters(new AllExceptionsFilter());
  app.useGlobalInterceptors(new CamelCaseInterceptor());
  app.enableShutdownHooks();

  if (config.get<string>('NODE_ENV') !== 'production') {
    const swagger = new DocumentBuilder()
      .setTitle('CodeBro API')
      .setDescription('Backend API for the CodeBro learning platform')
      .setVersion('1.0')
      .addBearerAuth(
        { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' },
        'access-token',
      )
      .build();
    SwaggerModule.setup(
      config.get<string>('SWAGGER_PATH') ?? 'api/docs',
      app,
      SwaggerModule.createDocument(app, swagger),
    );
  }

  await app.listen(Number(config.get<string>('PORT') ?? 3000), '0.0.0.0');
}

void bootstrap();
