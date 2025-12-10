import { Component, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { AuthService } from '../../core/auth.service';

@Component({
  standalone: true,
  selector: 'app-forgot-password',
  imports: [
    CommonModule, ReactiveFormsModule, RouterLink,
    MatCardModule, MatFormFieldModule, MatInputModule,
    MatButtonModule, MatSnackBarModule
  ],
  templateUrl: './forgot-password.component.html',
  styleUrls: ['./forgot-password.component.scss']
})
export class ForgotPasswordComponent {
  private fb = inject(FormBuilder);
  private auth = inject(AuthService);
  private snack = inject(MatSnackBar);

  loading = signal(false);
  ok = signal('');   // dipakai di template
  err = signal('');  // dipakai di template

  form = this.fb.group({
    email: ['', [Validators.required, Validators.email]],
  });

  async submit() {
    if (this.form.invalid || this.loading()) return;
    this.loading.set(true); this.ok.set(''); this.err.set('');

    const { email } = this.form.getRawValue();
    const redirectTo = `${window.location.origin}/auth/reset-password`; // wajib
    const { error } = await this.auth.resetPassword(String(email), redirectTo);

    this.loading.set(false);

    if (error) {
      const msg = `Gagal mengirim email reset: ${error.message}`;
      this.err.set(msg);
      this.snack.open(msg, 'Tutup', { duration: 4000, panelClass: ['snack-error'] });
    } else {
      const msg = 'Email reset password dikirim. Silakan cek inbox/spam.';
      this.ok.set(msg);
      this.snack.open(msg, 'Tutup', { duration: 4000, panelClass: ['snack-success'] });
    }
  }
}
