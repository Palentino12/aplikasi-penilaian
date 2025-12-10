import { Component, signal, effect, inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { Router } from '@angular/router';
import { supabase } from '../../core/supabase.client';
import { RolesService } from '../../core/roles.service';

@Component({
  standalone: true,
  selector: 'app-auth-callback',
  imports: [CommonModule],
  templateUrl: './callback.component.html',
  styleUrl: './callback.component.scss',
})
export class AuthCallbackComponent {
  err = signal('');
  private router = inject(Router);
  private roles  = inject(RolesService);

  constructor() {
    effect(async () => {
      const { data, error } = await supabase.auth.getSession();
      if (error) { this.err.set(error.message); return; }

      if (!data.session) {
        setTimeout(async () => {
          const again = await supabase.auth.getSession();
          if (!again.data.session) this.err.set('No session found. Try login again.');
          else this.redirect();
        }, 600);
      } else {
        this.redirect();
      }
    });
  }

  private async redirect() {
    const my = await this.roles.myRoles();
    if (my.includes('admin'))             return this.router.navigateByUrl('/admin');
    if (my.includes('direct_superior'))   return this.router.navigateByUrl('/superior/review');
    if (my.includes('superior_plus_one')) return this.router.navigateByUrl('/plusone/reviews');
    if (my.includes('staff'))             return this.router.navigateByUrl('/staff');
    if (my.includes('nonstaff'))          return this.router.navigateByUrl('/nonstaff');
    return this.router.navigateByUrl('/dashboard');
  }
}
