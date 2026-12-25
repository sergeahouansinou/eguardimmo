import { z } from 'zod';
import { rejectForeignOrigin } from './origin';
import { noStoreHeaders, problem, problems } from './problem';
import { callApi, upstreamHeaders } from './upstream';
import { readBoundedBody } from './body';
import { readServerEnv } from './env';
import type { ServerEnv } from './env';
import { clearedSessionCookie, currentSession, sealSession, sessionCookie } from './session';

const MAX_BODY_BYTES = 4096;
const FIELDS = ['email', 'password', 'code', 'recovery_code', 'email_code'] as const;
const DEFAULT_RETRY_SECONDS = 900;
const MAX_RETRY_SECONDS = 86_400;

const passwordSchema = z.object({
  email: z.string().min(1).max(255),
  password: z.string().min(1).max(255),
});

const credentialsSchema = passwordSchema
  .extend({
    code: z.string().min(1).max(10).optional(),
    recovery_code: z.string().min(1).max(64).optional(),
    email_code: z.string().regex(/^\d{6}$/).optional(),
  })
  .refine((value) => [value.code, value.recovery_code, value.email_code].some((factor) => factor !== undefined), {
    path: ['code'],
    message: 'required',
  });

const tokenResponseSchema = z.object({ data: z.object({ token: z.string().min(1) }) });
const emailCodeResponseSchema = z.object({
  data: z.object({ expires_in: z.number().int().positive(), resend_after: z.number().int().min(0) }),
});

const INVALID_MESSAGE = 'Identifiants ou code invalides.';

function invalidCredentials(fields: readonly string[] = ['email']): Response {
  const errors: Record<string, string[]> = {};
  for (const field of fields) errors[field] = [INVALID_MESSAGE];
  return problem({ status: 422, code: 'validation_failed', title: 'Données invalides', errors });
}

async function readCredentials(request: Request, schema: z.ZodType<object>): Promise<object | Response> {
  const body = await readBoundedBody(request, MAX_BODY_BYTES);
  if (body === null) return problems.tooLarge();
  let json: unknown;
  try {
    json = JSON.parse(new TextDecoder().decode(body));
  } catch {
    return problem({ status: 400, code: 'bad_request', title: 'Requête invalide' });
  }
  const parsed = schema.safeParse(json);
  if (parsed.success) return parsed.data;
  const fields = new Set(parsed.error.issues.map((issue) => String(issue.path[0] ?? 'email')));
  return invalidCredentials(FIELDS.filter((field) => fields.has(field)));
}

function retryAfter(response: Response): number {
  const seconds = Number(response.headers.get('retry-after'));
  return Number.isFinite(seconds) && seconds > 0 ? Math.min(Math.ceil(seconds), MAX_RETRY_SECONDS) : DEFAULT_RETRY_SECONDS;
}

function grant(env: ServerEnv, token: string): Response {
  const maxAge = env.CONSOLE_TOKEN_TTL_MINUTES * 60;
  const sealed = sealSession({ token, expiresAt: Date.now() + maxAge * 1000 }, env.CONSOLE_SESSION_SECRET);
  return new Response(null, { status: 204, headers: noStoreHeaders({ 'Set-Cookie': sessionCookie(sealed, maxAge) }) });
}

async function forwardCredentials(
  request: Request,
  schema: z.ZodType<object>,
  path: string,
): Promise<{ upstream: Response; env: ServerEnv } | Response> {
  const env = readServerEnv();
  if (!env) return problems.notConfigured();
  const foreign = rejectForeignOrigin(request, env.CONSOLE_PUBLIC_ORIGIN);
  if (foreign) return foreign;
  const credentials = await readCredentials(request, schema);
  if (credentials instanceof Response) return credentials;

  const upstream = await callApi(env, path, {
    method: 'POST',
    headers: upstreamHeaders(env, request, { 'Content-Type': 'application/json' }),
    body: JSON.stringify(credentials),
  });
  return upstream ? { upstream, env } : problems.unreachable();
}

async function refusal(upstream: Response): Promise<Response> {
  await upstream.body?.cancel();
  if (upstream.status === 422) return invalidCredentials();
  if (upstream.status === 429) {
    const seconds = retryAfter(upstream);
    return problem({ status: 429, code: 'too_many_requests', title: 'Trop de tentatives', retryAfterSeconds: seconds });
  }
  return problems.badGateway();
}

export async function handleLogin(request: Request): Promise<Response> {
  const forwarded = await forwardCredentials(request, credentialsSchema, '/api/v1/console/auth/token');
  if (forwarded instanceof Response) return forwarded;
  const { upstream, env } = forwarded;
  if (upstream.status !== 201) return refusal(upstream);
  const payload = tokenResponseSchema.safeParse(await upstream.json().catch(() => null));
  return payload.success ? grant(env, payload.data.data.token) : problems.badGateway();
}

export async function handleEmailCode(request: Request): Promise<Response> {
  const forwarded = await forwardCredentials(request, passwordSchema, '/api/v1/console/auth/email-code');
  if (forwarded instanceof Response) return forwarded;
  const { upstream } = forwarded;
  if (upstream.status !== 202) return refusal(upstream);
  const payload = emailCodeResponseSchema.safeParse(await upstream.json().catch(() => null));
  if (!payload.success) return problems.badGateway();
  return new Response(JSON.stringify(payload.data), { status: 202, headers: noStoreHeaders({ 'Content-Type': 'application/json' }) });
}

export async function handleLogout(request: Request): Promise<Response> {
  const cleared = { 'Set-Cookie': clearedSessionCookie() };
  const env = readServerEnv();
  if (!env) return problem({ status: 503, code: 'service_unavailable', title: 'Service indisponible' }, cleared);
  const foreign = rejectForeignOrigin(request, env.CONSOLE_PUBLIC_ORIGIN);
  if (foreign) return foreign;
  const session = currentSession(request, env.CONSOLE_SESSION_SECRET);
  if (!session) return new Response(null, { status: 204, headers: noStoreHeaders(cleared) });

  const upstream = await callApi(env, '/api/v1/console/auth/token', {
    method: 'DELETE',
    headers: upstreamHeaders(env, request, { Authorization: `Bearer ${session.token}` }),
  });
  if (upstream) await upstream.body?.cancel();
  if (upstream && (upstream.ok || upstream.status === 401)) return new Response(null, { status: 204, headers: noStoreHeaders(cleared) });
  return problem({ status: 502, code: 'revocation_failed', title: 'La session n’a pas pu être révoquée côté serveur' }, cleared);
}
