import {
  CallHandler,
  ExecutionContext,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import { Observable } from 'rxjs';
import { finalize } from 'rxjs/operators';
import { MetricsService } from './metrics.service';

interface MetricRequest {
  method: string;
  route?: { path?: string };
}

interface MetricResponse {
  statusCode: number;
}

@Injectable()
export class MetricsInterceptor implements NestInterceptor {
  constructor(private readonly metrics: MetricsService) {}

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    const http = context.switchToHttp();
    const request = http.getRequest<MetricRequest>();
    const response = http.getResponse<MetricResponse>();
    const startedAt = process.hrtime.bigint();

    return next.handle().pipe(
      finalize(() => {
        const durationSeconds = Number(process.hrtime.bigint() - startedAt) / 1e9;
        this.metrics.observeRequest(
          request.method,
          request.route?.path ?? 'unmatched',
          response.statusCode,
          durationSeconds,
        );
      }),
    );
  }
}
