import { Component, Inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { MatDialogModule, MatDialogRef, MAT_DIALOG_DATA } from '@angular/material/dialog';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';

// Tipe data untuk dikirim ke dialog
export interface ConfirmDialogData {
  title: string;
  message: string;
  confirmText?: string;
  cancelText?: string;
  color?: 'primary' | 'accent' | 'warn';
}

@Component({
  selector: 'app-confirm',
  standalone: true,
  imports: [CommonModule, MatDialogModule, MatButtonModule, MatIconModule],
  template: `
    <h2 mat-dialog-title class="dialog-title">
      <mat-icon [color]="data.color || 'primary'">
        {{ data.color === 'warn' ? 'warning' : 'help_outline' }}
      </mat-icon>
      <span>{{ data.title }}</span>
    </h2>
    <div mat-dialog-content>
      <p style="white-space: pre-wrap;">{{ data.message }}</p>
    </div>
    <div mat-dialog-actions align="end">
      <button mat-button (click)="onClose(false)">
        {{ data.cancelText || 'Cancel' }}
      </button>
      <button mat-flat-button [color]="data.color || 'primary'" (click)="onClose(true)" cdkFocusInitial>
        {{ data.confirmText || 'Confirm' }}
      </button>
    </div>
  `,
  styles: [`
    .dialog-title {
      display: flex;
      align-items: center;
      gap: 10px;
    }
  `]
})
export class ConfirmComponent {
  constructor(
    public dialogRef: MatDialogRef<ConfirmComponent, boolean>,
    @Inject(MAT_DIALOG_DATA) public data: ConfirmDialogData
  ) {}

  onClose(result: boolean): void {
    this.dialogRef.close(result);
  }
}
