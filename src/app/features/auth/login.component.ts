import { Component, signal, inject, NgZone, OnInit, OnDestroy } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';

import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatIconModule } from '@angular/material/icon';
import { MatButtonModule } from '@angular/material/button';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';

import { AuthService } from '../../core/auth.service';
import { RolesService, RoleName, resolveLandingByRoles } from '../../core/roles.service';
import { sessionSignal } from '../../core/supabase.client';

const CREDS_KEY = 'pap_saved_creds';
const LAST_EMAIL = 'pap_last_email';

@Component({
  standalone: true,
  selector: 'app-login',
  imports: [
    CommonModule, ReactiveFormsModule, RouterLink,
    MatCardModule, MatFormFieldModule, MatInputModule,
    MatCheckboxModule, MatIconModule, MatButtonModule, MatSnackBarModule
  ],
  templateUrl: './login.component.html',
  styleUrls: ['./login.component.scss'],
})
export class LoginComponent implements OnInit, OnDestroy {
  private fb     = inject(FormBuilder);
  private auth   = inject(AuthService);
  private roles  = inject(RolesService);
  private router = inject(Router);
  private snack  = inject(MatSnackBar);
  private zone   = inject(NgZone);

  private unsub: (() => void) | null = null;

  showPw   = false;
  loading  = signal(false);
  err      = signal('');
  remember = signal<boolean>(!!localStorage.getItem(LAST_EMAIL));

  form = this.fb.group({
    email: [localStorage.getItem(LAST_EMAIL) ?? '', [Validators.required, Validators.email]],
    password: ['', Validators.required],
  });

  ngOnInit() {
    // Restore remembered creds
    try {
      const saved = JSON.parse(localStorage.getItem(CREDS_KEY) || 'null') as { email?: string; pw?: string } | null;
      if (saved?.email) {
        this.form.patchValue({ email: saved.email });
        localStorage.setItem(LAST_EMAIL, saved.email);
      }
      if (saved?.pw) this.form.patchValue({ password: saved.pw });
      if (saved?.email || saved?.pw) this.remember.set(true);
    } catch {}

    // (Opsional) kalau mau sinkron realtime perubahan auth:
    const sub = this.auth.onAuthChange((_evt: any, session: any) => {
      sessionSignal.set(session ?? null);
    });
    this.unsub = () => { try { sub?.data?.subscription?.unsubscribe?.(); } catch {} };
  }

  ngOnDestroy() { try { this.unsub?.(); } catch {} }

  private saveCreds(email: string, pw: string) {
    localStorage.setItem(CREDS_KEY, JSON.stringify({ email, pw, at: Date.now() }));
    localStorage.setItem(LAST_EMAIL, email);
  }
  private clearCreds() {
    localStorage.removeItem(CREDS_KEY);
    localStorage.removeItem(LAST_EMAIL);
  }

  private pickLanding(roles: RoleName[]): string {
    return resolveLandingByRoles(roles);
  }

  async login() {
    if (this.form.invalid || this.loading()) return;
    this.loading.set(true);
    this.err.set('');

    const { email, password } = this.form.getRawValue();

    try {
      // 1) Sign-in (AuthService MUST return { data, error })
      const { data, error } = await this.auth.signIn(String(email), String(password));
      if (error) throw error;

      // 2) Refresh session cache & set signal
      const { data: sdata } = await this.auth.getSession();
      sessionSignal.set(sdata?.session ?? null);

      // 3) Remember creds or clear
      if (this.remember()) this.saveCreds(String(email!), String(password!));
      else this.clearCreds();

      // 4) Roles & redirect
      this.roles.clearCache?.();
      const mine = await this.roles.myRoles();
      const landing = this.pickLanding(mine);

      this.snack.open('Login berhasil!', 'Tutup', { duration: 2000, panelClass: ['snack-success'] });

      await this.zone.run(() => this.router.navigateByUrl(landing));
    } catch (e: any) {
      const msg = `Login gagal: ${e?.message ?? e}`;
      this.err.set(msg);
      this.snack.open(msg, 'Tutup', { duration: 4000, panelClass: ['snack-error'] });
    } finally {
      this.loading.set(false);
    }
  }

  async google() {
    try {
      await this.auth.signInWithGoogle(window.location.origin + '/auth/callback');
    } catch (e: any) {
      this.snack.open(e?.message ?? 'Google sign-in gagal', 'Tutup', { duration: 4000, panelClass: ['snack-error'] });
    }
  }
}
