// src/app/features/hierarchy/history-list/history-list.component.ts
import { Component, OnInit, inject, signal, computed, ViewChild, AfterViewInit, effect } from '@angular/core';
import { CommonModule, DatePipe } from '@angular/common';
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
import { FormsModule } from '@angular/forms';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { AdminService, HistoryRow } from '../../admin/admin.service';
import { RolesService, RoleName } from '../../../core/roles.service';

@Component({
  selector: 'app-history-list',
  standalone: true,
  imports: [
    CommonModule, RouterLink, FormsModule,
    MatCardModule, MatTableModule, MatButtonModule, MatIconModule,
    MatProgressBarModule, MatSnackBarModule, MatFormFieldModule,
    MatInputModule, MatSelectModule, DatePipe, MatPaginatorModule
  ],
  templateUrl: './history-list.component.html',
  styleUrls: ['./history-list.component.scss']
})
export class HistoryListComponent implements OnInit {
  private api = inject(AdminService);
  private snack = inject(MatSnackBar);
  private rolesService = inject(RolesService);

  loading = signal(true);
  error = signal('');
  pageTitle = signal('Report Archive');

  dataSource = new MatTableDataSource<HistoryRow>([]);
  @ViewChild(MatPaginator) paginator!: MatPaginator;
  private allRows = signal<HistoryRow[]>([]);

  q = signal<string>('');
  currentYear = signal(new Date().getFullYear());
  years = signal<number[]>([this.currentYear(), this.currentYear() - 1, this.currentYear() - 2]);
  private myRoles = signal<RoleName[]>([]);

  displayedColumns = ['employee', 'period', 'submitted_at', 'total_score', 'calibrated_score','actions'];

  constructor() {
    effect(() => {
      this.dataSource.data = this.filterData();
      if (this.paginator) this.paginator.firstPage();
    });
  }

  filteredRows = computed(() => {
    const query = this.q().toLowerCase();
    return this.allRows().filter(r =>
      !query ||
      (r.employee_name || '').toLowerCase().includes(query) ||
      (r.employee_position || '').toLowerCase().includes(query) ||
      (r.period_label || '').toLowerCase().includes(query)
    );
  });

  async ngOnInit() {
    this.loading.set(true);
    try {
      const roles = await this.rolesService.myRoles();
      this.myRoles.set(roles);
      await this.load();
    } catch (e: any) {
      this.error.set(e.message || 'Failed to load roles');
      this.snack.open(this.error(), 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  ngAfterViewInit() { this.dataSource.paginator = this.paginator; }

  async load() {
    this.loading.set(true);
    this.error.set('');
    try {
      const year = this.currentYear();
      const roles = this.myRoles();

      if (roles.includes('admin')) {
        this.pageTitle.set('Admin Archive');
        this.allRows.set(await this.api.getHierarchicalArchive(year));
      } else if (roles.includes('groupHead')) {
        this.pageTitle.set('Group Archive');
        this.allRows.set(await this.api.getHierarchicalArchive(year));
      } else if (roles.includes('cLevel')) {
        this.pageTitle.set('Directorate Archive');
        this.allRows.set(await this.api.getHierarchicalArchive(year));
      } else if (roles.includes('deptHead')) {
        this.pageTitle.set('Department Archive');
        this.allRows.set(await this.api.getDeptHeadArchive(year));
      } else {
        this.error.set('You do not have permission to view this page.');
      }
    } catch (e: any) {
      this.error.set(e.message || 'Failed to load archive');
      this.snack.open(this.error(), 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  private filterData() {
    const query = this.q().toLowerCase();
    return this.allRows().filter(r =>
      !query ||
      (r.employee_name || '').toLowerCase().includes(query) ||
      (r.employee_position || '').toLowerCase().includes(query) ||
      (r.period_label || '').toLowerCase().includes(query)
    );
  }

  onYearChange(year: number) {
    this.currentYear.set(year);
    this.load();
  }

  reload() {
    this.load();
  }
}
