import { Component, OnInit, inject, signal, computed, ViewChild, AfterViewInit, effect } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatTableDataSource, MatTableModule } from '@angular/material/table';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { AdminService, PendingPlusOneRow } from '../../admin/admin.service';

@Component({
  selector: 'app-review-list',
  standalone: true,
  imports: [
    CommonModule, FormsModule, RouterLink,
    MatCardModule, MatTableModule, MatButtonModule, MatIconModule,
    MatProgressBarModule, MatFormFieldModule, MatInputModule, MatSelectModule,
    MatSnackBarModule, DatePipe, MatPaginatorModule
  ],
  templateUrl: './review-list.component.html',
  styleUrls: ['./review-list.component.scss'],
})
export class ReviewListComponent implements OnInit {
  private api   = inject(AdminService);
  private snack = inject(MatSnackBar);

  loading = signal(false);
  error   = signal('');

  dataSource = new MatTableDataSource<PendingPlusOneRow>([]);
  @ViewChild(MatPaginator) paginator!: MatPaginator;
  rawReviews = signal<PendingPlusOneRow[]>([]);

  q = signal<string>('');
  statusFilter = signal('');
  kindFilter   = signal<'all' | 'plan' | 'scoring'>('all');

  displayedColumns = ['employee', 'period', 'submitted_at', 'status', 'actions'];

  statuses = computed(() =>
    [...new Set(this.rawReviews().map(r => r.status))].sort()
  );

  constructor() {
    effect(() => {
      this.dataSource.data = this.filterData();
      if (this.paginator) this.paginator.firstPage();
    });
  }

  async ngOnInit() { await this.reload(); }

  ngAfterViewInit() {
    this.dataSource.paginator = this.paginator;
  }

  async reload() {
    this.loading.set(true);
    this.error.set('');
    try {
      const rows = await this.api.superiorListAllPending();
      this.rawReviews.set(rows ?? []);
    } catch (e:any) {
      const msg = e?.message ?? 'Failed to load pending reviews.';
      this.error.set(msg);
      this.snack.open(msg, 'Close', { duration: 4000 });
    } finally {
      this.loading.set(false);
    }
  }

   private filterData(): PendingPlusOneRow[] {
    const q = this.q().toLowerCase();
    const st = this.statusFilter();
    const kd = this.kindFilter();
    return (this.rawReviews() ?? []).filter(r => {
      const matchQ =
        !q ||
        r.employee_name.toLowerCase().includes(q) ||
        (r.employee_position || '').toLowerCase().includes(q) ||
        r.period_label.toLowerCase().includes(q);
      const matchS = !st || r.status === st;
      const matchK = kd === 'all' || r.kind === kd;
      return matchQ && matchS && matchK;
    });
  }
}
