// src/app/core/supabase.client.ts
import { createClient, type Session, type AuthChangeEvent } from '@supabase/supabase-js';
import { environment } from '../../environments/environment';
import { signal } from '@angular/core';

export const supabase = createClient(environment.supabaseUrl, environment.supabaseAnonKey, {
  db: {
    schema: 'pap',
  },
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true,
  },
});

export const sessionSignal = signal<Session | null>(null);

supabase.auth.getSession()
  .then(({ data }) => sessionSignal.set(data.session))
  .catch(() => { });

supabase.auth.onAuthStateChange((_evt: AuthChangeEvent, session: Session | null) => {
  sessionSignal.set(session);
});
