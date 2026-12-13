import { MetricsController } from './metrics.controller';

function buildController(token?: string) {
  const metrics = { render: jest.fn().mockReturnValue('# metrics\n') };
  const config = {
    get: jest.fn((key: string) => (key === 'METRICS_TOKEN' ? token : undefined)),
  };
  return {
    controller: new MetricsController(metrics as never, config as never),
    metrics,
  };
}

describe('MetricsController', () => {
  it('serves the exposition when no token is configured', () => {
    const { controller } = buildController();
    expect(controller.render()).toBe('# metrics\n');
  });

  it('requires the bearer token when configured', () => {
    const { controller, metrics } = buildController('secret');

    expect(() => controller.render()).toThrow('Metrics token is required');
    expect(() => controller.render('Bearer wrong')).toThrow();
    expect(controller.render('Bearer secret')).toBe('# metrics\n');
    expect(metrics.render).toHaveBeenCalled();
  });
});
