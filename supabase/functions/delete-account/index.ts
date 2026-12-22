import { createClient } from 'jsr:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (request.method !== 'POST') {
    return json({ error: 'Method not allowed.' }, 405);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const authorization = request.headers.get('Authorization');
  if (!supabaseUrl || !anonKey || !serviceKey || !authorization) {
    return json({ error: 'Authentication configuration is missing.' }, 401);
  }

  const caller = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false },
  });
  const service = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  try {
    const { data: authData, error: authError } = await caller.auth.getUser();
    if (authError || !authData.user) {
      return json({ error: 'Authentication required.' }, 401);
    }

    const userId = authData.user.id;
    let reason: string | null = null;
    try {
      const text = await request.text();
      if (text.trim().length > 0) {
        const body = JSON.parse(text);
        if (body != null && typeof body === 'object' && typeof body.reason === 'string') {
          const trimmed = body.reason.trim();
          reason = trimmed.length > 0 ? trimmed.slice(0, 500) : null;
        }
      }
    } catch (_) {
      // Ignore malformed optional body and proceed with null reason.
    }

    const { data: rpcData, error: rpcError } = await caller.rpc(
      'delete_my_account',
      { p_reason: reason },
    );
    if (rpcError) {
      return json({ error: errorMessage(rpcError) }, 400);
    }

    let authCleanup: 'deleted' | 'anonymized_and_banned' | 'rpc_only' = 'deleted';
    const { error: deleteError } = await service.auth.admin.deleteUser(userId);
    if (deleteError) {
      console.error(JSON.stringify({
        event: 'delete_account_auth_delete_failed',
        userId,
        message: errorMessage(deleteError),
      }));

      const { error: banError } = await service.auth.admin.updateUserById(userId, {
        email: `deleted+${userId}@deleted.local`,
        email_confirm: true,
        ban_duration: '876000h',
        user_metadata: {
          deleted: true,
          deleted_at: new Date().toISOString(),
          full_name: 'Deleted User',
        },
      });
      if (banError) {
        console.error(JSON.stringify({
          event: 'delete_account_auth_ban_failed',
          userId,
          message: errorMessage(banError),
        }));
        authCleanup = 'rpc_only';
      } else {
        authCleanup = 'anonymized_and_banned';
      }
    }

    return json({ deleted: true, authCleanup, result: rpcData }, 200);
  } catch (error) {
    const message = errorMessage(error);
    console.error(JSON.stringify({
      event: 'delete_account_failed',
      message,
    }));
    return json({ error: message }, 400);
  }
});

function errorMessage(error: unknown): string {
  if (error instanceof Error && error.message.trim().length > 0) {
    return error.message;
  }
  if (error != null && typeof error === 'object') {
    const value = error as Record<string, unknown>;
    for (const key of ['message', 'error_description', 'details', 'error']) {
      const candidate = value[key];
      if (typeof candidate === 'string' && candidate.trim().length > 0) {
        return candidate;
      }
    }
    try {
      return JSON.stringify(value);
    } catch (_) {
      // Fall through to the safe generic response.
    }
  }
  return 'Account deletion failed.';
}

function json(body: Record<string, unknown>, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

