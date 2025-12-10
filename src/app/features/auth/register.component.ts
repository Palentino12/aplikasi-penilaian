import { Component, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { AuthService } from '../../core/auth.service';

@Component({
  standalone: true,
  selector: 'app-register',
  imports: [
    CommonModule, ReactiveFormsModule, RouterLink,
    MatCardModule, MatFormFieldModule, MatInputModule,
    MatButtonModule, MatIconModule, MatSnackBarModule
  ],
  templateUrl: './register.component.html',
  styleUrls: ['./register.component.scss']
})
export class RegisterComponent {
  private fb = inject(FormBuilder);
  private auth = inject(AuthService);
  private router = inject(Router);
  private snack = inject(MatSnackBar);

  loading = signal(false);
  showPw = false;   // dipakai di template
  showPw2 = false;  // dipakai di template
  ok = signal('');  // dipakai di template
  err = signal(''); // dipakai di template

  form = this.fb.group({
    username: ['', [Validators.required]],
    password: ['', [Validators.required, Validators.minLength(6)]],
    confirm : ['', [Validators.required]],
    email   : ['', [Validators.required, Validators.email]],
    firstName: ['', Validators.required],
    lastName : ['', Validators.required],
  });

  // dipakai di template
  mismatch = () => this.form.value.password !== this.form.value.confirm;

  // dipakai di template: (ngSubmit)="submit()"
 // src/app/features/auth/register.component.ts
  async submit() {
    if (this.form.invalid || this.mismatch() || this.loading()) return;
    this.loading.set(true); this.ok.set(''); this.err.set('');

    const v = this.form.getRawValue();

    const { data, error } = await this.auth.signUp(
      String(v.email),
      String(v.password),
      {
        username: String(v.username),
        first_name: String(v.firstName),
        last_name: String(v.lastName),
      }
    );

    if (error) {
      const msg = `Registrasi gagal: ${error.message}`;
      this.err.set(msg);
      this.loading.set(false);
      this.snack.open(msg, 'Tutup', { duration: 4000, panelClass: ['snack-error'] });
      return;
    }

    // ⬇️ Penting: selalu keluar jika session otomatis dibuat
    if (data.session) {
      try { await this.auth.signOut(); } catch {}
    }

    this.loading.set(false);

    // Info & redirect ke login
    const msg = 'Akun dibuat. Silakan login menggunakan email & password yang baru dibuat.';
    this.ok.set(msg);
    this.snack.open(msg, 'Tutup', { duration: 4500, panelClass: ['snack-success'] });
    this.router.navigateByUrl('/auth/login');
  }
}
