import { Component, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { MatCardModule } from '@angular/material/card';
import { MatTableModule } from '@angular/material/table';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { AdminService } from '../admin.service';

@Component({
  standalone: true,
  selector: 'app-admin-progress',
  imports: [CommonModule, MatCardModule, MatTableModule, MatSnackBarModule],
  templateUrl: './admin-progress.component.html',
  styleUrls: ['./admin-progress.component.scss'],
})
export class AdminProgressComponent {
  private api = inject(AdminService);
  private snack = inject(MatSnackBar);

  loading = signal(true);
  rows = signal<any[]>([]);
  displayedColumns = ['year','period','department','draft','in_review','submitted','finalized','total'];

  async ngOnInit(){
    try{
      this.rows.set(await this.api.listProgress());
    }catch(e:any){
      this.snack.open(`Gagal load progress: ${e.message || e}`, 'Tutup', { duration: 3500 });
    }finally{
      this.loading.set(false);
    }
  }
}
