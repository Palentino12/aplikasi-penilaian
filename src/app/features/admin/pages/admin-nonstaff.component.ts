import { Component, inject, signal, OnInit, computed, ViewChild, AfterViewInit, effect } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { MatCardModule } from '@angular/material/card';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatIconModule } from '@angular/material/icon';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatSelectModule } from '@angular/material/select';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';
import { MatTableDataSource, MatTableModule } from '@angular/material/table';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatPaginator, MatPaginatorModule } from '@angular/material/paginator';
import { MatSort, MatSortModule } from '@angular/material/sort';
import { AdminService, DisciplinaryReportRow } from '../admin.service';
import { RolesService } from '../../../core/roles.service';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';
import {
  DisciplinaryRecordComponent,
  DisciplinaryDialogData,
  DisciplinaryDialogResult
} from '../dialogs/disciplinary-record/disciplinary-record.component';

type UserOption = { employee_id: number; name: string | null; email: string };
type AppraisalOption = { appraisal_id: number; employee_name: string; period_label: string; employee_id: number };

@Component({
  standalone: true,
  selector: 'app-admin-nonstaff',
  imports: [
    CommonModule, FormsModule,
    MatCardModule, MatTableModule, MatButtonModule, MatInputModule, MatSnackBarModule,
    MatProgressBarModule, MatIconModule, MatFormFieldModule, MatSelectModule,
    MatCheckboxModule, MatDialogModule, MatPaginatorModule, MatSortModule // Tambahkan Module
  ],
  templateUrl: './admin-nonstaff.component.html',
  styleUrls: ['./admin-nonstaff.component.scss'],
})
export class AdminNonStaffComponent implements OnInit, AfterViewInit {
  private api = inject(AdminService);
  private snack = inject(MatSnackBar);
  private rolesService = inject(RolesService);
  private dialog = inject(MatDialog);

  loading = signal(true);
  isAdmin = signal(false);
  error = signal('');
  isImporting = signal(false);

  // Data Source untuk Tabel (Penting untuk Pagination)
  dataSource = new MatTableDataSource<DisciplinaryReportRow>([]);

  @ViewChild(MatPaginator) paginator!: MatPaginator;
  @ViewChild(MatSort) sort!: MatSort;

  // Data mentah
  allRows = signal<DisciplinaryReportRow[]>([]);
  userOptions = signal<UserOption[]>([]);
  appraisalOptions = signal<AppraisalOption[]>([]);

  // Filters
  q = signal<string>('');
  filterDept = signal<string>('');
  filterPeriod = signal<string>('');
  filterYear = signal<number | null>(null);

  displayedColumns = [
    'employee', 'position_dept','company', 'period',
    'absence', 'sick',
    'w1', 'w2', 'w3',
    'blockade',
    'actions'
  ];

  // Computed Options
  deptOptions = computed(() => {
    const depts = this.allRows().map(r => r.User?.department).filter(Boolean) as string[];
    return [...new Set(depts)].sort();
  });

  periodOptions = computed(() => {
    const periods = this.allRows().map(r => r.appraisal?.appraisalperiod?.name).filter(Boolean) as string[];
    return [...new Set(periods)].sort();
  });

  // Ambil list tahun unik dari data created_at record
  yearOptions = computed(() => {
    const years = this.allRows().map(r => {
       // Gunakan created_at dari service yang sudah diperbaiki
       return new Date(r.created_at ?? new Date()).getFullYear();
    });
    return [...new Set(years)].sort((a, b) => b - a);
  });

  // Logic Filtering
  filteredRows = computed(() => {
    const s = this.q().toLowerCase();
    const dept = this.filterDept();
    const period = this.filterPeriod();
    const year = this.filterYear();

    return this.allRows().filter(row => {
      const user = row.User;
      const periodName = row.appraisal?.appraisalperiod?.name;
      const rowYear = new Date(row.created_at ?? new Date()).getFullYear();

      const matchesSearch = !s ||
        (user?.name || '').toLowerCase().includes(s) ||
        (user?.email || '').toLowerCase().includes(s) ||
        (user?.position || '').toLowerCase().includes(s);

      const matchesDept = !dept || user?.department === dept;
      const matchesPeriod = !period || periodName === period;
      const matchesYear = !year || rowYear === year;

      return matchesSearch && matchesDept && matchesPeriod && matchesYear;
    });
  });

  constructor() {
    // Update DataSource setiap kali hasil filter berubah
    effect(() => {
      this.dataSource.data = this.filteredRows();
      if (this.paginator) {
        this.paginator.firstPage(); // Reset ke halaman 1 saat filter berubah
      }
    });
  }

  onFileSelected(event: any) {
    const file = event.target.files[0];
    if (!file) return;

    this.isImporting.set(true);
    const reader = new FileReader();
    reader.onload = async (e: any) => {
      const text = e.target.result;
      const json = this.csvToJson(text);
      if (json.length === 0) {
        this.snack.open('CSV is empty or invalid', 'Close');
        this.isImporting.set(false);
        return;
      }
      try {
        const res = await this.api.importDisciplinaryRecords(json);
        this.snack.open(`Success: ${res.success}, Failed: ${res.failed}`, 'OK');
        this.reload();
      } catch (err: any) {
        this.snack.open(err.message, 'Close');
      } finally {
        this.isImporting.set(false);
        event.target.value = '';
      }
    };
    reader.readAsText(file);
  }

  private csvToJson(csv: string): any[] {
    const lines = csv.split(/\r?\n/); // Handle Windows/Linux line endings
    const result = [];

    for (let i = 1; i < lines.length; i++) {
      const line = lines[i].trim();
      if (!line) continue;

      // Regex untuk memisahkan CSV dengan benar (mengabaikan koma di dalam kutip)
      const re_value = /(?!\s*$)\s*(?:'([^']*)'|"([^"]*)"|([^,'"\s\\]*(?:\s+[^,'"\s\\]+)*))\s*(?:,|$)/g;
      const cols: string[] = [];
      let match;

      // Ambil semua kolom dalam baris
      while ((match = re_value.exec(line)) !== null) {
        // match[1] = single quoted, match[2] = double quoted, match[3] = unquoted
        cols.push(match[1] || match[2] || match[3] || '');
      }

      // Pastikan kolom cukup (Email, Company, Period = 3 minimal)
      if (cols.length < 3) continue;

      // Mapping Data
      result.push({
        email: cols[0],
        company: cols[1],
        period: cols[2],
        absence: parseInt(cols[3] || '0'),
        sick: parseInt(cols[4] || '0'),
        w1: (cols[5]?.toLowerCase() === 'true' || cols[5] === '1'),
        w2: (cols[6]?.toLowerCase() === 'true' || cols[6] === '1'),
        w3: (cols[7]?.toLowerCase() === 'true' || cols[7] === '1'),
        blockade: (cols[8]?.toLowerCase() === 'true' || cols[8] === '1')
      });
    }
    return result;
  }

  downloadTemplate() {
    // Update Template Header
    const csvContent = "email,company,period,absence,sick,w1,w2,w3,blockade\nuser@example.com,PT ABC,Mid Year,0,0,false,false,false,false";
    const blob = new Blob([csvContent], { type: 'text/csv' });
    const url = window.URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'disciplinary_template_v2.csv';
    a.click();
    window.URL.revokeObjectURL(url);
  }

  async ngOnInit(){
    await this.reload();
    this.loadDialogOptions();
  }

  ngAfterViewInit() {
    // Hubungkan paginator dan sort ke dataSource
    this.dataSource.paginator = this.paginator;
    this.dataSource.sort = this.sort;

    // Custom sorting strategy (opsional, karena struktur nested object)
    this.dataSource.sortingDataAccessor = (item, property) => {
      switch(property) {
        case 'employee': return item.User?.name || '';
        case 'position_dept': return item.User?.department || '';
        case 'period': return item.appraisal?.appraisalperiod?.name || '';
        case 'absence': return item.absence_days;
        case 'sick': return item.sick_days;
        default: return (item as any)[property];
      }
    };
  }

  async loadDialogOptions() {
    try {
      const [users, appraisals] = await Promise.all([
        this.api.listUserOptions(),
        this.api.listScoringAppraisalOptions()
      ]);
      this.userOptions.set(users);
      this.appraisalOptions.set(appraisals as AppraisalOption[]);
    } catch (e: any) {
      console.error('Failed load options', e);
    }
  }

  async reload(){
    this.loading.set(true);
    this.error.set('');
    try {
      const roles = await this.rolesService.myRoles();
      this.isAdmin.set(roles.includes('admin'));
      this.allRows.set(await this.api.listNonStaff());
    } catch(e:any){
      this.error.set(e.message || 'Failed to load data');
      this.snack.open(this.error(), 'Close', { duration: 3500 });
    } finally {
      this.loading.set(false);
    }
  }

  // OPEN DIALOG (CREATE/EDIT)
  async openDialog(row?: DisciplinaryReportRow) {
    const dialogRef = this.dialog.open(DisciplinaryRecordComponent, {
      width: '600px',
      data: {
        allUsers: this.userOptions(),
        allAppraisals: this.appraisalOptions(),
        record: {
          record_id: row?.record_id,
          employee_id: row?.employee_id ?? null,
          appraisal_id: row?.appraisal_id ?? null,
          absence_days: row?.absence_days ?? 0,
          sick_days: row?.sick_days ?? 0,
          warning_1: row?.warning_1 ?? false,
          warning_2: row?.warning_2 ?? false,
          warning_3: row?.warning_3 ?? false,
          blockade: row?.blockade ?? false,
        }
      } as DisciplinaryDialogData
    });

    const result: DisciplinaryDialogResult | undefined = await dialogRef.afterClosed().toPromise();

    if (result) {
      this.loading.set(true);
      try {
        await this.api.upsertNonStaff(result.payload);
        this.snack.open('Record saved successfully.', 'OK', { duration: 2000 });
        await this.reload();
      } catch (e: any) {
        this.snack.open(`Failed to save: ${e.message}`, 'Close', { duration: 3500 });
      } finally {
        this.loading.set(false);
      }
    }
  }

  // DELETE FUNCTION
  async deleteRecord(row: DisciplinaryReportRow) {
    const ref = this.dialog.open(ConfirmComponent, {
      width: '400px',
      data: {
        title: 'Delete Record',
        message: `Are you sure you want to delete the disciplinary record for <b>${row.User?.name}</b>?`,
        confirmText: 'Delete',
        color: 'warn'
      }
    });

    const confirmed = await ref.afterClosed().toPromise();
    if (!confirmed) return;

    this.loading.set(true);
    try {
      await this.api.deleteNonStaff(row.record_id);
      this.snack.open('Record deleted successfully.', 'OK', { duration: 2000 });
      // Hapus dari list lokal tanpa reload ke server agar cepat
      this.allRows.update(rows => rows.filter(r => r.record_id !== row.record_id));
    } catch (e: any) {
      this.snack.open(`Failed to delete: ${e.message}`, 'Close', { duration: 3500 });
    } finally {
      this.loading.set(false);
    }
  }
}
