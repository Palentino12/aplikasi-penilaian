// src/app/features/auth/reset-password.component.ts
import { Component, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';
import { supabase } from '../../core/supabase.client';
import { AuthService } from '../../core/auth.service';
import type { AuthChangeEvent, Session } from '@supabase/supabase-js';

@Component({
  standalone: true,
  selector: 'app-reset-password',
  imports: [
    CommonModule, ReactiveFormsModule, RouterLink,
    MatCardModule, MatFormFieldModule, MatInputModule, MatButtonModule
  ],
  templateUrl: './reset-password.component.html',
  styleUrls: ['./reset-password.component.scss']
})
export class ResetPasswordComponent {
  private fb = inject(FormBuilder);
  private auth = inject(AuthService);

  loading = signal(false);
  ok = signal(''); err = signal('');
  hasSession = signal(false);

  form = this.fb.group({
    password: ['', [Validators.required, Validators.minLength(6)]],
    confirm:  ['', [Validators.required]],
  });
  mismatch = () => this.form.value.password !== this.form.value.confirm;

  constructor() {
    supabase.auth
      .getSession()
      .then(({ data }: { data: { session: Session | null } }) =>
        this.hasSession.set(!!data.session)
      );

    supabase.auth.onAuthStateChange(
      (_e: any, session: Session | null) =>
        this.hasSession.set(!!session)
    );
  }

  async save() {
    if (this.form.invalid || this.mismatch() || this.loading()) return;
    this.loading.set(true); this.err.set(''); this.ok.set('');

    const { error } = await this.auth.updatePassword(this.form.value.password!);

    this.loading.set(false);
    if (error) this.err.set(error.message);
    else this.ok.set('Password diperbarui. Silakan login.');
  }
}
