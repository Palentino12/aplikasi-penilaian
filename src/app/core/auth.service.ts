// src/app/core/auth.service.ts
import { Injectable, inject } from '@angular/core';
import { supabase, sessionSignal } from './supabase.client';

@Injectable({ providedIn: 'root' })
export class AuthService {
  // gunakan token DI SupabaseClient (diprovider di app.config.ts)

  async signIn(email: string, password: string) {
    const { data, error } = await supabase.auth.signInWithPassword({ email, password });
    if (!error) {
      // refresh cache sessionSignal supaya guard tidak bingung
      const { data: s } = await supabase.auth.getSession();
      sessionSignal.set(s.session ?? null);
    }
    return { data, error };
  }

  signUp(email: string, password: string, meta?: Record<string, any>) {
    return supabase.auth.signUp({ email, password, options: { data: meta || {} } });
  }

  signInWithGoogle(redirectTo: string) {
    return supabase.auth.signInWithOAuth({ provider: 'google', options: { redirectTo } });
  }

  resetPassword(email: string, redirectTo: string) {
    return supabase.auth.resetPasswordForEmail(email, { redirectTo });
  }

  updatePassword(newPassword: string) {
    return supabase.auth.updateUser({ password: newPassword });
  }

  async signOut() {
    const r = await supabase.auth.signOut();
    // bersihkan sessionSignal
    sessionSignal.set(null);
    return r;
  }

  getSession() { return supabase.auth.getSession(); }
  onAuthChange(cb: Parameters<typeof supabase.auth.onAuthStateChange>[0]) {
    return supabase.auth.onAuthStateChange(cb);
  }
}
