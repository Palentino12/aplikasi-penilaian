import { CommonModule } from '@angular/common';
import { Component, OnInit, inject, signal, computed } from '@angular/core';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { FormsModule } from '@angular/forms';
import { MatToolbarModule } from '@angular/material/toolbar';
import { MatChipsModule } from '@angular/material/chips';
import { MatCardModule } from '@angular/material/card';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatTableModule } from '@angular/material/table';
import { MatIconModule } from '@angular/material/icon';
import { MatButtonModule } from '@angular/material/button';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatTooltipModule } from '@angular/material/tooltip';
import { MatDividerModule } from '@angular/material/divider';
import { CdkDragDrop, DragDropModule, moveItemInArray } from '@angular/cdk/drag-drop';
import { MatDialog, MatDialogModule } from '@angular/material/dialog';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { ConfirmComponent } from '../../../shared/dialogs/confirm/confirm.component';
import { AdminService } from '../admin.service';

export interface SubRow {
  subaspect_id: string;
  aspect_id: string;
  name: string;
  weight: number;
  order_index: number;
}

export interface AspectRow {
  aspect_id: string;
  template_id: string;
  name: string;
  weight: number;
  order_index: number;
  editable_staff: boolean;
  editable_nonstaff: boolean;
  subs?: SubRow[];
}

@Component({
  standalone: true,
  selector: 'app-template-builder',
  templateUrl: './template-builder.component.html',
  styleUrls: ['./template-builder.component.scss'],
  imports: [
    CommonModule, FormsModule, RouterLink, MatToolbarModule,
    MatChipsModule, MatCardModule, MatFormFieldModule,
    MatInputModule, MatCheckboxModule, MatTableModule,
    MatIconModule, MatButtonModule, MatProgressBarModule,
    MatTooltipModule, MatDividerModule, DragDropModule,
    MatDialogModule, MatSnackBarModule
  ],
})
export class TemplateBuilderComponent implements OnInit {
  private route = inject(ActivatedRoute);
  private api = inject(AdminService);
  private dialog = inject(MatDialog);
  private snack = inject(MatSnackBar);

  // meta
  templateId = signal<string>('');
  templateName = signal<string>('');
  templateAudience = signal<'staff' | 'nonstaff'>('staff'); // menentukan flag editable_* mana yang dipakai

  // ui
  loading = signal(false);
  error = signal('');

  // data
  aspects = signal<AspectRow[]>([]);
  currentAspectId = signal<string | null>(null);

  // derived flags
  isStaffTpl = computed(() => this.templateAudience() === 'staff');

  // form: aspect
  newAspect = { name: '', weight: 0, order_index: 1, editable: false };
  editingAspectId = signal<string | null>(null);
  editAspect = signal<Partial<AspectRow & { editable: boolean }>>({});

  // form: sub-aspect
  newSub = { name: '', weight: 0, order_index: 1 };
  editingSubId = signal<string | null>(null);
  editSub = signal<Partial<SubRow>>({});

  // === computed helpers ===
  currentAspect = computed<AspectRow | null>(() => {
    const id = this.currentAspectId();
    if (!id) return null;
    return this.aspects().find(a => a.aspect_id === id) ?? null;
  });

  totalAspectWeight = computed(
    () => (this.aspects() ?? []).reduce((s, a) => s + (Number(a.weight) || 0), 0)
  );

  remainingAspectWeight = computed(() => Math.max(0, 100 - this.totalAspectWeight()));

  subs = computed<SubRow[]>(() => this.currentAspect()?.subs ?? []);

  totalSubWeight = computed(
    () => (this.subs() ?? []).reduce((s, a) => s + (Number(a.weight) || 0), 0)
  );

  remainingSubWeight = computed(
    () => Math.max(0, (this.currentAspect()?.weight ?? 0) - this.totalSubWeight())
  );

  /** Getter sederhana untuk menghindari salah-binding computed di template */
  get canAddSubBtn(): boolean {
    const ca = this.currentAspect();
    if (!ca) return false;

    // hanya larang jika aspek editable (sesuai requirement)
    if (ca.editable_staff || ca.editable_nonstaff) return false;

    const nm = (this.newSub.name ?? '').trim();
    const w = Number(this.newSub.weight ?? 0);
    const remaining = this.remainingSubWeight();

    return !!nm && w >= 0 && w <= remaining;
  }

  ngOnInit(): void {
    const id = this.route.snapshot.paramMap.get('templateId') ?? '';
    this.templateId.set(id);
    this.load();
  }

  // normalize dari API -> model UI
  private normalizeAspect(a: any): AspectRow {
    return {
      ...a,
      editable_staff: !!(a.editable_staff ?? false),
      editable_nonstaff: !!(a.editable_nonstaff ?? false),
      subs: (a.subs ?? []).slice().sort((x: SubRow, y: SubRow) => x.order_index - y.order_index),
    } as AspectRow;
  }

  async load() {
    try {
      this.loading.set(true);
      this.error.set('');

      const meta = await this.api.getTemplateMeta(this.templateId());
      this.templateName.set(meta?.name ?? '');
      this.templateAudience.set((meta?.audience as any) === 'nonstaff' ? 'nonstaff' : 'staff');

      const tpl = await this.api.getTemplateStructure(this.templateId());
      const rows = (tpl?.aspects ?? []).map(a => this.normalizeAspect(a));
      rows.sort((a, b) => a.order_index - b.order_index);
      this.aspects.set(rows);

      if (rows.length && !this.currentAspectId()) {
        this.currentAspectId.set(rows[0].aspect_id);
      }
      this.newAspect.order_index = (rows.length || 0) + 1;
      this.newSub.order_index = ((this.currentAspect()?.subs?.length) || 0) + 1;
    } catch (e: any) {
      this.error.set(e?.message || 'Failed to load template structure.');
    } finally {
      this.loading.set(false);
    }
  }

  // ===== Aspects =====
  async addAspect() {
    const nm = this.newAspect.name.trim();
    if (!nm || this.remainingAspectWeight() <= 0) return;

    const body: any = {
      template_id: this.templateId(),
      name: nm,
      weight: Number(this.newAspect.weight || 0),
      order_index: Number(this.newAspect.order_index || (this.aspects().length + 1)),
      editable_staff: this.isStaffTpl() ? !!this.newAspect.editable : false,
      editable_nonstaff: this.isStaffTpl() ? false : !!this.newAspect.editable,
    };

    try {
      this.loading.set(true);
      const saved = await this.api.upsertTemplateAspect(body);
      const normalized = this.normalizeAspect(saved);
      const rows = [...this.aspects(), normalized].sort((a, b) => a.order_index - b.order_index);
      this.aspects.set(rows);
      this.newAspect = { name: '', weight: 0, order_index: rows.length + 1, editable: false };
    } catch (e: any) {
      this.snack.open(e?.message || 'Failed to add aspect.', 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  selectAspect(a: AspectRow) {
    this.currentAspectId.set(a.aspect_id);
    this.newSub.order_index = ((a.subs?.length) || 0) + 1;
  }

  beginEditAspect(a: AspectRow) {
    this.editingAspectId.set(a.aspect_id);
    this.editAspect.set({
      ...a,
      editable: this.isStaffTpl() ? !!a.editable_staff : !!a.editable_nonstaff,
    });
  }

  async saveAspect() {
    const row = this.editAspect();
    if (!row || !row.aspect_id) return;

    const body: any = {
      aspect_id: row.aspect_id,
      template_id: row.template_id ?? this.templateId(),
      name: String(row.name ?? ''),
      weight: Number(row.weight || 0),
      order_index: Number(row.order_index || 1),
      editable_staff: this.isStaffTpl() ? !!row.editable : false,
      editable_nonstaff: this.isStaffTpl() ? false : !!row.editable,
    };

    try {
      this.loading.set(true);
      const saved = this.normalizeAspect(await this.api.upsertTemplateAspect(body));
      const arr = this.aspects()
        .map(a => (a.aspect_id === saved.aspect_id ? { ...a, ...saved } : a))
        .sort((a, b) => a.order_index - b.order_index);
      this.aspects.set(arr);
      this.cancelEditAspect();
    } catch (e: any) {
      this.snack.open(e?.message || 'Failed to save aspect.', 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  cancelEditAspect() {
    this.editingAspectId.set(null);
    this.editAspect.set({});
  }

  async deleteAspect(a: AspectRow) {
    const ref = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: {
        title: 'Delete Aspect',
        message: `Delete "${a.name}" and all its sub-aspects?`,
        confirmText: 'Delete',
        color: 'warn'
      }
    });
    const ok = await ref.afterClosed().toPromise();
    if (!ok) return;

    try {
      this.loading.set(true);
      await this.api.deleteTemplateAspect(a.aspect_id);
      const arr = this.aspects().filter(x => x.aspect_id !== a.aspect_id);
      arr.forEach((x, i) => (x.order_index = i + 1));
      this.aspects.set(arr);
      if (this.currentAspectId() === a.aspect_id) {
        this.currentAspectId.set(arr.length ? arr[0].aspect_id : null);
      }
      this.snack.open('Aspect deleted', 'OK', { duration: 2000 });
    } catch (e: any) {
      this.snack.open(e?.message || 'Failed to delete aspect.', 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async dropAspect(ev: CdkDragDrop<AspectRow[]>) {
    const arr = this.aspects().slice();
    moveItemInArray(arr, ev.previousIndex, ev.currentIndex);
    arr.forEach((x, i) => (x.order_index = i + 1));
    this.aspects.set(arr);

    try {
      await this.api.reorderTemplateAspects(this.templateId(), arr.map(a => a.aspect_id));
    } catch (e: any) {
      this.snack.open(`Failed to reorder aspects: ${e?.message}`, 'Close');
    }
  }

  // ===== Sub-aspects =====
  async addSub() {
    const ca = this.currentAspect();
    if (!ca || !this.canAddSubBtn) return;

    const w = Number(this.newSub.weight || 0);
    if (w === 0) {
      const ref = this.dialog.open(ConfirmComponent, {
        width: '450px',
        data: {
          title: 'Confirm Weight',
          message: `Are you sure you want to add this sub-aspect with 0% weight?`,
          confirmText: 'Add'
        }
      });
      const ok = await ref.afterClosed().toPromise();
      if (!ok) return;
    }

    const body = {
      aspect_id: ca.aspect_id,
      name: this.newSub.name.trim(),
      weight: w,
      order_index: Number(this.newSub.order_index || ((ca.subs?.length || 0) + 1)),
    };

    try {
      this.loading.set(true);
      const saved = await this.api.upsertTemplateSubAspect(body);
      const arr = this.aspects().slice();
      const idx = arr.findIndex(x => x.aspect_id === ca.aspect_id);
      if (idx >= 0) {
        const subs = [...(arr[idx].subs ?? []), saved].sort((a, b) => a.order_index - b.order_index);
        arr[idx] = { ...arr[idx], subs };
      }
      this.aspects.set(arr);
      this.newSub = {
        name: '',
        weight: 0,
        order_index: ((this.currentAspect()?.subs?.length) || 0) + 1
      };
    } catch (e: any) {
      this.snack.open(e?.message || 'Failed to add sub-aspect.', 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  beginEditSub(s: SubRow) {
    this.editingSubId.set(s.subaspect_id);
    this.editSub.set({ ...s });
  }

  async saveSub() {
    const row = this.editSub();
    if (!row || !row.subaspect_id) return;

    try {
      this.loading.set(true);
      const saved = await this.api.upsertTemplateSubAspect({
        subaspect_id: row.subaspect_id,
        aspect_id: row.aspect_id!,
        name: String(row.name ?? ''),
        weight: Number(row.weight || 0),
        order_index: Number(row.order_index || 1),
      });

      const ca = this.currentAspect();
      if (ca) {
        const arr = this.aspects().slice();
        const idx = arr.findIndex(x => x.aspect_id === ca.aspect_id);
        if (idx >= 0) {
          const subs = (arr[idx].subs ?? [])
            .map(s => (s.subaspect_id === saved.subaspect_id ? { ...s, ...saved } : s))
            .sort((a, b) => a.order_index - b.order_index);
          arr[idx] = { ...arr[idx], subs };
          this.aspects.set(arr);
        }
      }
      this.cancelEditSub();
    } catch (e: any) {
      this.snack.open(e?.message || 'Failed to save sub-aspect.', 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  cancelEditSub() {
    this.editingSubId.set(null);
    this.editSub.set({});
  }

  async deleteSub(s: SubRow) {
    const ref = this.dialog.open(ConfirmComponent, {
      width: '450px',
      data: { title: 'Delete Sub-Aspect', message: `Delete "${s.name}"?`, confirmText: 'Delete', color: 'warn' }
    });
    const ok = await ref.afterClosed().toPromise();
    if (!ok) return;

    try {
      this.loading.set(true);
      await this.api.deleteTemplateSubAspect(s.subaspect_id);

      const ca = this.currentAspect();
      if (ca) {
        const arr = this.aspects().slice();
        const idx = arr.findIndex(x => x.aspect_id === ca.aspect_id);
        if (idx >= 0) {
          const subs = (arr[idx].subs ?? []).filter(x => x.subaspect_id !== s.subaspect_id);
          subs.forEach((x, i) => (x.order_index = i + 1));
          arr[idx] = { ...arr[idx], subs };
          this.aspects.set(arr);
        }
      }
      this.snack.open('Sub-aspect deleted', 'OK', { duration: 2000 });
    } catch (e: any) {
      this.snack.open(e?.message || 'Failed to delete sub-aspect.', 'Close');
    } finally {
      this.loading.set(false);
    }
  }

  async dropSub(ev: CdkDragDrop<SubRow[]>) {
    const ca = this.currentAspect();
    if (!ca) return;

    const arr = this.aspects().slice();
    const idx = arr.findIndex(x => x.aspect_id === ca.aspect_id);
    if (idx < 0) return;

    const subs = (arr[idx].subs ?? []).slice();
    moveItemInArray(subs, ev.previousIndex, ev.currentIndex);
    subs.forEach((x, i) => (x.order_index = i + 1));
    arr[idx] = { ...arr[idx], subs };
    this.aspects.set(arr);

    try {
      await this.api.reorderTemplateSubAspects(ca.aspect_id, subs.map(s => s.subaspect_id));
    } catch (e: any) {
      this.snack.open(`Failed to reorder sub-aspects: ${e?.message}`, 'Close');
    }
  }
}
