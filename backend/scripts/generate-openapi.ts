/* eslint-disable no-console */
import { NestFactory } from '@nestjs/core';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { AppModule } from '../src/app.module';

// The spec is generated without touching PostgreSQL or Redis: Prisma's connect
// is skipped and Redis connects lazily.
process.env.PRISMA_SKIP_CONNECT = 'true';
process.env.JWT_ACCESS_SECRET ??= 'openapi-generation-access-secret';
process.env.JWT_REFRESH_SECRET ??= 'openapi-generation-refresh-secret';
process.env.CORS_ORIGINS ??= 'http://localhost:3000';

async function main(): Promise<void> {
  const app = await NestFactory.create(AppModule, { logger: false });
  app.setGlobalPrefix('api/v1');
  const config = new DocumentBuilder()
    .setTitle('CodeBro API')
    .setDescription('Backend API for the CodeBro learning platform')
    .setVersion('1.0')
    .addBearerAuth(
      { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' },
      'access-token',
    )
    .build();
  const document = SwaggerModule.createDocument(app, config);
  const output = join(__dirname, '..', 'openapi.json');
  writeFileSync(output, `${JSON.stringify(document, null, 2)}\n`);
  await app.close();
  console.log(`OpenAPI document written to ${output}`);
}

void main();
