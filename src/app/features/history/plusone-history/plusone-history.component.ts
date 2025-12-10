import { Component, OnInit, inject, signal, ViewChild, AfterViewInit } from '@angular/core';
import { CommonModule, DatePipe, DecimalPipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MatCardModule } from '@angular/material/card';
import { MatTableDataSource, MatTableModule } from '@angular/material/table';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatSelectModule } from '@angular/material/select';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { MatSort, MatSortModule } from '@angular/material/sort';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { RouterLink } from '@angular/router';

import { AdminService, HistoryRow } from '../../admin/admin.service';

@Component({
  selector: 'app-plusone-history',
  standalone: true,
  imports: [
    CommonModule, FormsModule, RouterLink, DatePipe, DecimalPipe,
    MatCardModule, MatTableModule, MatButtonModule, MatIconModule,
    MatInputModule, MatFormFieldModule, MatSelectModule, MatPaginatorModule,
    MatSortModule, MatProgressBarModule, MatSnackBarModule
  ],
  templateUrl: './plusone-history.component.html',
  styleUrls: ['./plusone-history.component.scss']
})
export class PlusoneHistoryComponent implements OnInit, AfterViewInit {
  private api = inject(AdminService);
  private snack = inject(MatSnackBar);

  loading = signal(true);
  error = signal('');
  historyData = signal<HistoryRow[]>([]);

  currentYear = signal<number>(new Date().getFullYear());
  years = signal<number[]>([this.currentYear(), this.currentYear() - 1, this.currentYear() - 2]);

  dataSource = new MatTableDataSource<HistoryRow>([]);
  displayedColumns: string[] = ['employee', 'period', 'submitted_at', 'total_score', 'calibrated_score',  'actions'];

  @ViewChild(MatPaginator) paginator!: MatPaginator;
  @ViewChild(MatSort) sort!: MatSort;

  async ngOnInit() {
    await this.load();
  }

  ngAfterViewInit() {
    this.dataSource.paginator = this.paginator;
    this.dataSource.sort = this.sort;
  }

  async load() {
    this.loading.set(true);
    this.error.set('');
    try {
      const data = await this.api.getPlusOneHistory(this.currentYear());
      this.historyData.set(data || []);
      this.dataSource.data = data || [];
    } catch (e: any) {
      const msg = e.message || 'Failed to load history';
      this.error.set(msg);
      this.snack.open(msg, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  onYearChange(year: number) {
    this.currentYear.set(year);
    this.load();
  }

  reload() {
    this.load();
  }
}
