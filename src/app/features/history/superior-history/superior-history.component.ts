import { Component, OnInit, inject, signal, ViewChild, AfterViewInit } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
import { RouterLink } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatTableDataSource, MatTableModule } from '@angular/material/table';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatSelectModule } from '@angular/material/select';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { AdminService, HistoryRow } from '../../admin/admin.service';

@Component({
  selector: 'app-superior-history',
  standalone: true,
  imports: [
    CommonModule, RouterLink, MatCardModule, MatTableModule,
    MatButtonModule, MatIconModule, MatProgressBarModule, MatSnackBarModule,
    MatFormFieldModule, MatSelectModule, DatePipe, MatPaginatorModule
  ],
  templateUrl: './superior-history.component.html',
  styleUrls: ['./superior-history.component.scss']
})
export class SuperiorHistoryComponent implements OnInit {
  private api = inject(AdminService);
  private snack = inject(MatSnackBar);

  loading = signal(false);
  error = signal('');

  currentYear = signal(new Date().getFullYear());
  years = signal<number[]>([this.currentYear(), this.currentYear() - 1, this.currentYear() - 2]);

  dataSource = new MatTableDataSource<HistoryRow>([]);
  @ViewChild(MatPaginator) paginator!: MatPaginator;

  displayedColumns = ['employee', 'period', 'submitted_at', 'total_score', 'calibrated_score','actions'];

  async ngOnInit() {
    await this.load();
  }

  ngAfterViewInit() {
    this.dataSource.paginator = this.paginator;
  }

  async load() {
    this.loading.set(true);
    this.error.set('');
    try {
      const data = await this.api.getSuperiorHistory(this.currentYear());
      this.dataSource.data = data || [];
    } catch (e: any) {
      this.error.set(e.message || 'Failed to load history');
      this.snack.open(this.error(), 'Close', { duration: 4000 });
    } finally {
      this.loading.set(false);
    }
  }

  onYearChange(year: number) {
    this.currentYear.set(year);
    this.load();
  }
}
