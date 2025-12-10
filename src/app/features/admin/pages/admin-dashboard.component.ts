import { Component, effect, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { MatCardModule } from '@angular/material/card';
import { AdminService, AdminDashboardData } from '../admin.service';

@Component({
  standalone: true,
  selector: 'app-admin-dashboard',
  imports: [CommonModule, MatCardModule],
  templateUrl: './admin-dashboard.component.html',
  styleUrls: ['./admin-dashboard.component.scss']
})
export class AdminDashboardComponent {
  loading = signal(true);
  err = signal<string | null>(null);
  data = signal<AdminDashboardData | null>(null);

  constructor(private admin: AdminService) {
    effect(async () => {
      try {
        this.loading.set(true);
        this.err.set(null);
        const d = await this.admin.getDashboardData();
        this.data.set(d);
      } catch (e: any) {
        this.err.set(e?.message ?? String(e));
      } finally {
        this.loading.set(false);
      }
    });
  }

  get periodLabel() {
    const p = this.data()?.period;
    return p ? `${p.year} • ${p.period}` : '—';
    // contoh: "2025 • mid-year"
  }
}
