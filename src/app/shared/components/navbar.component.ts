import { Component, signal, effect, Input } from '@angular/core';
import { CommonModule } from '@angular/common';
import { Router } from '@angular/router';
import { supabase } from '../../core/supabase.client';
import { RolesService } from '../../core/roles.service';

@Component({
  selector: 'app-navbar',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './navbar.component.html',
  styleUrls: ['./navbar.component.scss'],
})
export class NavbarComponent {
  // diisi AppShell untuk buka/tutup sidebar mobile
  @Input() toggleSidebar?: () => void;

  roles = signal<string[]>([]);
  constructor(private rolesSvc: RolesService, private router: Router) {
    effect(async () => this.roles.set(await this.rolesSvc.myRoles()));
  }

  async logout() {
    await supabase.auth.signOut();
    this.rolesSvc.clearCache();
    this.router.navigate(['/auth/login']);
  }
}
