import { Component, OnInit, inject, signal, ViewChild, AfterViewInit, computed } from '@angular/core';
import { CommonModule } from '@angular/common';
import { MatCardModule } from '@angular/material/card';
import { MatTableModule, MatTableDataSource } from '@angular/material/table';
import { MatCheckboxChange, MatCheckboxModule } from '@angular/material/checkbox';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatIconModule } from '@angular/material/icon';
import { MatButtonModule } from '@angular/material/button';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatTooltipModule } from '@angular/material/tooltip';
import { DynConfigService, StageRow, ActorRow } from '../dyn-config.service';
import { MatPaginator, MatPaginatorModule, PageEvent } from '@angular/material/paginator';

// Tipe helper untuk mempermudah pencarian di map
type ActorPermissions = {
  can_view: boolean;
  can_edit: boolean;
  can_submit: boolean;
  can_calibrate: boolean;
};

@Component({
  selector: 'app-actor-matrix',
  standalone: true,
  imports: [
    CommonModule, MatCardModule, MatTableModule, MatPaginatorModule,
    MatCheckboxModule, MatProgressBarModule, MatIconModule,
    MatButtonModule, MatSnackBarModule, MatTooltipModule,
  ],
  templateUrl: './actor-matrix.component.html',
  styleUrl: './actor-matrix.component.scss'
})
export class ActorMatrixComponent implements OnInit, AfterViewInit  {
  private svc = inject(DynConfigService);
  private snack = inject(MatSnackBar);

  loading = signal(true);
  stages = signal<StageRow[]>([]);
  roles = signal<string[]>([]);

  // Map untuk menyimpan state: 'stage_code|role_code' -> ActorPermissions
  actorMap = signal<Map<string, ActorPermissions>>(new Map());

  dataSource = new MatTableDataSource<any>([]);

  pageIndex = signal(0);
  pageSize = signal(10);

  pagedStages = computed(() => {
    const start = this.pageIndex() * this.pageSize();
    const end = start + this.pageSize();
    return this.stages().slice(start, end);
  });
  // ViewChild Paginator
  @ViewChild(MatPaginator) paginator!: MatPaginator;

  // Kolom tabel dinamis: 'stage', lalu setiap role
  displayedColumns = signal<string[]>(['stage']);
  gridTemplateCols = signal<string>('260px');

  async ngOnInit() {
    await this.loadData();
  }

  ngAfterViewInit() {
    this.dataSource.paginator = this.paginator;
  }

  async loadData() {
    this.loading.set(true);
    try {
      const [stages, roles, actors] = await Promise.all([
        this.svc.listStages(),
        this.svc.roleCodes(),
        this.svc.listActors()
      ]);

      const sortedStages = stages.sort((a, b) => a.stage_code.localeCompare(b.stage_code));
      const sortedRoles  = roles.sort();

      this.stages.set(sortedStages);
      this.roles.set(sortedRoles);
      this.actorMap.set(this.buildActorMap(actors));

      const cols = `260px ${sortedRoles.map(() => 'minmax(110px,1fr)').join(' ')}`;
      this.gridTemplateCols.set(cols);
    } catch (e: any) {
      this.snack.open(`Error loading data: ${e.message}`, 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  onPageChange(e: PageEvent) {
    this.pageIndex.set(e.pageIndex);
    this.pageSize.set(e.pageSize);
  }

  trackByRole = (_: number, r: string) => r;
  trackByStage = (_: number, s: StageRow) => s.stage_code;

  /* Mengubah array ActorRow menjadi Map untuk pencarian O(1) di template */
  private buildActorMap(actors: ActorRow[]): Map<string, ActorPermissions> {
    const map = new Map<string, ActorPermissions>();
    for (const actor of actors) {
      const key = `${actor.stage_code}|${actor.role_code}`;
      map.set(key, {
        can_view: actor.can_view,
        can_edit: actor.can_edit,
        can_submit: actor.can_submit,
        can_calibrate: actor.can_calibrate
      });
    }
    return map;
  }

  /* Mendapatkan status centang untuk checkbox */
  getPerm(stage_code: string, role_code: string, perm: 'view' | 'edit' | 'submit'| 'calibrate'): boolean {
    const key = `${stage_code}|${role_code}`;
    const permissions = this.actorMap().get(key);
    if (!permissions) return false;

    switch (perm) {
      case 'view': return permissions.can_view;
      case 'edit': return permissions.can_edit;
      case 'submit': return permissions.can_submit;
      case 'calibrate': return permissions.can_calibrate;
      default: return false;
    }
  }

  /* Handle saat checkbox di-toggle */
  async toggle(stage_code: string, role_code: string, perm: 'view' | 'edit' | 'submit'| 'calibrate', event: MatCheckboxChange
  ) {
    const checked = event.checked;
    const key = `${stage_code}|${role_code}`;

    // Ambil state saat ini atau buat baru
    const currentPerms = this.actorMap().get(key) ?? {
      can_view: false,
      can_edit: false,
      can_submit: false,
      can_calibrate: false
    };

    // Buat data baru untuk dikirim ke service
    const updatedRow: ActorRow = {
      stage_code,
      role_code,
      can_view: perm === 'view' ? checked : currentPerms.can_view,
      can_edit: perm === 'edit' ? checked : currentPerms.can_edit,
      can_submit: perm === 'submit' ? checked : currentPerms.can_submit,
      can_calibrate: perm === 'calibrate' ? checked : currentPerms.can_calibrate
    };

    try {
      // Panggil service untuk menyimpan ke DB
      await this.svc.toggleActor(updatedRow);

      // Update state lokal di signal agar UI langsung responsif
      this.actorMap.update(map => {
        const newMap = new Map(map);
        newMap.set(key, {
          can_view: updatedRow.can_view,
          can_edit: updatedRow.can_edit,
          can_submit: updatedRow.can_submit,
          can_calibrate: updatedRow.can_calibrate
        });
        return newMap;
      });

    } catch (e: any) {
      this.snack.open(`Error updating permission: ${e.message}`, 'Close');
      event.source.checked = !checked;
    }
  }
}
