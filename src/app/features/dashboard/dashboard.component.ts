import { Component, signal, effect, inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { MatCardModule } from '@angular/material/card';
import { MatIconModule } from '@angular/material/icon';
import { MatButtonModule } from '@angular/material/button';
import { RolesService } from '../../core/roles.service';
import { supabase } from '../../core/supabase.client';

@Component({
  standalone: true,
  selector: 'app-dashboard',
  imports: [CommonModule, MatCardModule, MatIconModule, MatButtonModule],
  templateUrl: './dashboard.component.html',
  styleUrl: './dashboard.component.scss'
})
export class DashboardComponent {
  private rolesSvc = inject(RolesService);

  // State untuk data user
  userName = signal<string>('User');
  roles = signal<string[]>([]);

  // Mapping role code
  private roleLabels: Record<string, string> = {
    'admin': 'Administrator',
    'staff': 'Staff',
    'nonstaff': 'Non-Staff',
    'direct_superior': 'Direct Superior',
    'superior_plus_one': 'Superior (+1)',
    'deptHead': 'Department Head',
    'groupHead': 'Group Head',
    'cLevel': 'C-Level',
    'admin_dept': 'Department Admin',
    'visitor': 'Visitor'
  };

  constructor() {
    // Ambil Roles & Nama User saat inisialisasi
    effect(async () => {
      // Ambil Roles
      const myRoles = await this.rolesSvc.myRoles();
      this.roles.set(myRoles);

      // Ambil Nama User dari Supabase Profile
      const { data: { session } } = await supabase.auth.getSession();
      if (session?.user) {
        const { data: profile } = await supabase
          .from('User')
          .select('name')
          .eq('auth_user_id', session.user.id)
          .single();

        // Fallback: Jika profil belum ada, pakai email, atau metadata Google
        const fullName = profile?.name
          ?? session.user.user_metadata?.['full_name']
          ?? session.user.user_metadata?.['name']
          ?? session.user.email?.split('@')[0]
          ?? 'User';

        this.userName.set(fullName);
      }
    });
  }

  // Helper untuk mengubah role_code (misal: direct_superior) jadi label (Direct Superior)
  getRoleLabel(code: string): string {
    return this.roleLabels[code] || code; // Fallback ke code jika tidak ada di map
  }

  isVisitor() {
    return this.roles().length === 0 || this.roles().includes('visitor');
  }
}
