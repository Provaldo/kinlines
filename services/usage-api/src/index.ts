// Kinlines usage API (ADR-0024, ADR-0028): receives usage and crash reports, nothing else. No read endpoint (T10).
import { handleRequest, type Limiter } from './handler';
import { D1Store } from './store';

export interface Env {
  DB: D1Database;
  LIMITER?: Limiter;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    try {
      return await handleRequest(request, { store: new D1Store(env.DB), limiter: env.LIMITER });
    } catch (e) {
      // Only the error's kind: never the request, its body or the stored data (T11).
      console.error('usage-api: internal error', e instanceof Error ? e.name : 'unknown');
      return new Response(JSON.stringify({ code: 'error' }), {
        status: 500,
        headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' },
      });
    }
  },

  async scheduled(_controller: ScheduledController, env: Env): Promise<void> {
    await new D1Store(env.DB).deleteExpired();
  },
} satisfies ExportedHandler<Env>;
