import { handleEmailCode } from '@/server/login';

export function POST(request: Request): Promise<Response> {
  return handleEmailCode(request);
}
