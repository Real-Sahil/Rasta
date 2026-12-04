import { describe, it, expect } from 'vitest';
import { routeFeedbackBody } from './routeFeedbackApi';

describe('route feedback body', () => {
  it('rounds the point to ~100 m, trims the step and maps the source', () => {
    expect(routeFeedbackBody({ problem: 'road_closed', lat: 31.52049, lng: 74.35871, step: '  Turn right onto Canal Road ', source: 'network' }))
      .toEqual({ problem: 'road_closed', lat: 31.52, lng: 74.359, road: 'Turn right onto Canal Road', source: 'osrm', platform: 'web' });
    const b = routeFeedbackBody({ problem: 'other', lat: 31.5, lng: 74.3, step: 'x'.repeat(200), source: 'estimate' });
    expect(b.road).toHaveLength(80);
    expect(b.source).toBe('estimate');
    expect(routeFeedbackBody({ problem: 'voice', lat: 31.5, lng: 74.3, step: '   ', source: 'network' }).road).toBeNull();
  });
});
