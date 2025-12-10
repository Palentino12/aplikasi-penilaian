import { Component, inject, signal } from '@angular/core';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { CommonModule } from '@angular/common';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';

@Component({
  standalone: true,
  selector: 'app-period-dates-dialog',
  imports: [CommonModule, MatDialogModule, MatFormFieldModule, MatInputModule, MatButtonModule],
  template: `
  <h2 mat-dialog-title>Set dates</h2>
  <div mat-dialog-content class="grid">
    <mat-form-field appearance="outline">
      <mat-label>Start at</mat-label>
      <input matInput type="date" [value]="startDate()" (input)="startDate.set($any($event.target).value)" />
    </mat-form-field>

    <mat-form-field appearance="outline">
      <mat-label>End at</mat-label>
      <input matInput type="date" [value]="endDate()" (input)="endDate.set($any($event.target).value)" />
    </mat-form-field>
  </div>
  <div mat-dialog-actions style="display:flex; justify-content:flex-end; gap:8px;">
    <button mat-button (click)="close()">Cancel</button>
    <button mat-raised-button color="primary" (click)="save()">Save</button>
  </div>
  `,
  styles: [`.grid{display:grid;gap:12px;grid-template-columns:1fr 1fr;}`]
})
export class PeriodDatesDialogComponent {
  private ref = inject(MatDialogRef<PeriodDatesDialogComponent>);
  private data = inject(MAT_DIALOG_DATA) as { start_at?: string|null; end_at?: string|null };

  // simpan sebagai yyyy-MM-dd agar cocok dengan <input type="date">
  private isoToDateOnly(v?: string|null){
    if (!v) return '';
    return new Date(v).toISOString().slice(0,10);
  }

  startDate = signal<string>(this.isoToDateOnly(this.data?.start_at));
  endDate   = signal<string>(this.isoToDateOnly(this.data?.end_at));

  close(){ this.ref.close(); }

  // kirim balik dalam ISO 8601 (00:00Z) agar service seragam
  toISO(dateOnly: string){
    if (!dateOnly) return null;
    const d = new Date(dateOnly + 'T00:00:00Z');
    return d.toISOString();
  }

  save(){
    this.ref.close({
      start_at: this.toISO(this.startDate()),
      end_at: this.toISO(this.endDate()),
    });
  }
}
