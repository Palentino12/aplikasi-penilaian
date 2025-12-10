import { Component, OnInit, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatIconModule } from '@angular/material/icon';
import { MatButtonModule } from '@angular/material/button';
import { MatDividerModule } from '@angular/material/divider';
import { AppraisalViewService, ReadOnlyView } from './appraisal-view.service';

@Component({
  selector: 'app-appraisal-view',
  standalone: true,
  imports: [
    CommonModule, RouterLink, MatCardModule, MatProgressBarModule,
    MatIconModule, MatButtonModule, MatDividerModule
  ],
  templateUrl: './appraisal-view.component.html',
  styleUrls: ['./appraisal-view.component.scss']
})
export class AppraisalViewComponent implements OnInit {
  private route = inject(ActivatedRoute);
  private viewSvc = inject(AppraisalViewService);

  loading = signal(true);
  error = signal('');
  appraisal = signal<ReadOnlyView | null>(null);

  ngOnInit(): void {
    const id = Number(this.route.snapshot.paramMap.get('appraisalId'));
    if (id > 0) {
      this.load(id);
    } else {
      this.error.set('Invalid Appraisal ID.');
    }
  }

  async load(id: number) {
    this.loading.set(true);
    this.error.set('');
    try {
      this.appraisal.set(await this.viewSvc.getAppraisalView(id));
    } catch (e: any) {
      this.error.set(e.message || 'Failed to load report');
    } finally {
      this.loading.set(false);
    }
  }
}
