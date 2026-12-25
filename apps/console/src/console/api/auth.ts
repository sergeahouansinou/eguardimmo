import { ApiError, createApiClient } from '@eguardimmo/api';
import type { ApiClient } from '@eguardimmo/api';
import { emailCodeResponseSchema, LOGIN_LOCK_SECONDS, loginInputSchema } from '../schemas';
import type { LoginResult } from '../schemas';
import type { AuthApi } from '../source';
import { consoleOrigin } from './origin';

function refusal(error: unknown): { status: 'invalid' } | { status: 'locked'; retryAfterSeconds: number } {
  if (error instanceof ApiError && error.status === 422) return { status: 'invalid' };
  if (error instanceof ApiError && error.status === 429) return { status: 'locked', retryAfterSeconds: error.retryAfterSeconds ?? LOGIN_LOCK_SECONDS };
  throw error;
}

export function createApiAuth(client: ApiClient = createApiClient({ baseUrl: consoleOrigin() })): AuthApi {
  const openSession = async (body: Record<string, string>): Promise<LoginResult> => {
    try {
      await client.post('/session', body);
      return { status: 'ok' };
    } catch (error) {
      return refusal(error);
    }
  };

  return {
    login: async (rawInput) => {
      const parsed = loginInputSchema.safeParse(rawInput);
      if (!parsed.success) return { status: 'invalid' };
      return openSession({ email: parsed.data.email.trim(), password: parsed.data.password, code: parsed.data.code });
    },
    requestEmailCode: async (rawInput) => {
      const parsed = loginInputSchema.pick({ email: true, password: true }).safeParse(rawInput);
      if (!parsed.success) return { status: 'invalid' };
      try {
        const payload = await client.post('/session/email-code', { email: parsed.data.email.trim(), password: parsed.data.password });
        const { data } = emailCodeResponseSchema.parse(payload);
        return { status: 'sent', expiresInSeconds: data.expires_in, resendAfterSeconds: data.resend_after };
      } catch (error) {
        return refusal(error);
      }
    },
    loginWithEmailCode: async (rawInput) => {
      const parsed = loginInputSchema.safeParse(rawInput);
      if (!parsed.success) return { status: 'invalid' };
      return openSession({ email: parsed.data.email.trim(), password: parsed.data.password, email_code: parsed.data.code });
    },
    signOut: async () => {
      await client.delete('/session');
    },
  };
}
