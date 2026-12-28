import { createClient } from 'npm:@supabase/supabase-js@2.45.4';
import { AwsClient } from 'npm:aws4fetch@1.0.20';

const BUCKET_URL = 'https://s3.us-east-005.backblazeb2.com/rubeem-mysemesters-files';
const LIMIT = 10e9; // per user and for everyone together
const env = (k: string) => Deno.env.get(k)!;
const b2 = new AwsClient({ accessKeyId: env('B2_KEY_ID'), secretAccessKey: env('B2_APP_KEY'), service: 's3', region: 'us-east-005' });
const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};
const reply = (body: unknown, status = 200) => Response.json(body, { status, headers: cors });

async function presign(method: string, key: string, headers: Record<string, string> = {}) {
  const url = `${BUCKET_URL}/${key}?X-Amz-Expires=900`;
  const signed = await b2.sign(url, { method, headers, aws: { signQuery: true, allHeaders: true } });
  return signed.url;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  try {
    const auth = req.headers.get('Authorization') ?? '';
    const asUser = createClient(env('SUPABASE_URL'), env('SUPABASE_ANON_KEY'), { global: { headers: { Authorization: auth } } });
    const admin = createClient(env('SUPABASE_URL'), env('SUPABASE_SERVICE_ROLE_KEY'));
    const { data: { user } } = await asUser.auth.getUser(auth.replace('Bearer ', ''));
    if (!user) return reply({ error: 'Please log in again' }, 401);

    const { action, id, size, owner } = await req.json();
    if (!/^[a-z0-9]{6,30}$/.test(id)) return reply({ error: 'Bad file id' }, 400);

    if (action === 'upload') {
      if (!Number.isInteger(size) || size < 0) return reply({ error: 'Bad size' }, 400);
      const { data: used, error } = await admin.rpc('b2_total');
      if (error) throw error;
      const mine = await asUser.rpc('my_usage');
      if (mine.error) throw mine.error;
      if (Number(used) + size > LIMIT || Number(mine.data) + size > LIMIT) return reply({ error: 'Storage is full' }, 400);
      const saved = await admin.from('b2_files').insert({ id, owner: user.id, size });
      if (saved.error) throw saved.error;
      return reply({ url: await presign('PUT', `${user.id}/${id}`, { 'content-length': String(size) }) });
    }

    if (action === 'url') {
      if (owner !== user.id) {
        const { data: allowed } = await asUser.rpc('can_read_file', { object_name: `${owner}/${id}` });
        if (!allowed) return reply({ error: 'You do not have access to this file' }, 403);
      }
      const { data: row, error } = await admin.from('b2_files').select('id').eq('owner', owner).eq('id', id).maybeSingle();
      if (error) throw error;
      return reply({ url: row ? await presign('GET', `${owner}/${id}`) : null });
    }

    if (action === 'remove') {
      const res = await b2.fetch(`${BUCKET_URL}/${user.id}/${id}`, { method: 'DELETE' });
      if (!res.ok && res.status !== 404) throw new Error('B2 delete failed ' + res.status);
      const gone = await admin.from('b2_files').delete().eq('owner', user.id).eq('id', id);
      if (gone.error) throw gone.error;
      return reply({ ok: true });
    }
    return reply({ error: 'Unknown action' }, 400);
  } catch (e) {
    console.error(e);
    return reply({ error: (e as Error).message ?? 'Server error' }, 500);
  }
});
