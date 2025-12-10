import { Routes } from '@angular/router';
import { authGuard } from './core/auth.guard';
import { roleGuard } from './core/role.guard';
import { ensureAppraisalResolver } from './features/shared/scoring-form/ensure-appraisal.resolver';

// --- IMPOR HALAMAN RIWAYAT ---
import { MyHistoryComponent } from './features/history/my-history/my-history.component';
import { SuperiorHistoryComponent } from './features/history/superior-history/superior-history.component';
import { PlusoneHistoryComponent } from './features/history/plusone-history/plusone-history.component';
import { AppraisalViewComponent } from './features/shared/appraisal-view/appraisal-view.component';
import { HistoryListComponent } from './features/hierarchy/history-list/history-list.component';

// --- Import Admin components  ---
import { AdminDashboardComponent } from './features/admin/pages/admin-dashboard.component';
import { AdminUsersComponent } from './features/admin/pages/admin-users.component';
import { AdminPeriodsComponent } from './features/admin/pages/admin-periods.component';
import { AdminTemplatesComponent } from './features/admin/pages/admin-templates.component';
import { TemplateBuilderComponent } from './features/admin/pages/template-builder.component';
import { AdminProgressComponent } from './features/admin/pages/admin-progress.component';
import { AdminNonStaffComponent } from './features/admin/pages/admin-nonstaff.component';
import { RolesComponent } from './features/admin/rbac/roles/roles.component';
import { OrgStructureComponent } from './features/admin/pages/org-structure/org-structure.component';

// Import Workflow config components
import { StageListComponent } from './features/admin/dyn-config/stage-list/stage-list.component';
import { EdgeListComponent } from './features/admin/dyn-config/edge-list/edge-list.component';
import { ActorMatrixComponent } from './features/admin/dyn-config/actor-matrix/actor-matrix.component';
import { BindingListComponent } from './features/admin/dyn-config/binding-list/binding-list.component';
import { GuardsComponent } from './features/admin/dyn-config/guards/guards.component';
import { StageTesterComponent } from './features/admin/dyn-config/stage-tester/stage-tester.component';
import { AuditLogComponent } from './features/admin/audit/audit-log/audit-log.component';

import { ReviewListComponent } from './features/hierarchy/review-list/review-list.component';
import { ReviewFormComponent } from './features/hierarchy/review-form/review-form.component';
import { PlanReviewComponent } from './features/hierarchy/plan-review/plan-review.component';

export const routes: Routes = [
  // ===== AUTH  =====
  { path: 'auth/login',           loadComponent: () => import('./features/auth/login.component').then(m => m.LoginComponent) },
  { path: 'auth/register',        loadComponent: () => import('./features/auth/register.component').then(m => m.RegisterComponent) },
  { path: 'auth/forgot-password', loadComponent: () => import('./features/auth/forgot-password.component').then(m => m.ForgotPasswordComponent) },
  { path: 'auth/reset-password',  loadComponent: () => import('./features/auth/reset-password.component').then(m => m.ResetPasswordComponent) },
  { path: 'auth/callback',        loadComponent: () => import('./features/auth/callback.component').then(m => m.AuthCallbackComponent) },

  // ===== APP SHELL =====
  {
    path: '',
    canActivate: [authGuard],
    loadComponent: () => import('./shared/components/app-shell.component').then(m => m.AppShellComponent),
    children: [
      { path: '', redirectTo: 'dashboard', pathMatch: 'full' },

      // ===== GENERAL PAGES  =====
      {
        path: 'dashboard',
        // No specific role needed beyond being authenticated, handled by shell's authGuard
        loadComponent: () => import('./features/dashboard/dashboard.component').then(m => m.DashboardComponent),
      },
      {
        path: 'my-appraisal',
        canActivate: [roleGuard], data: { roles: ['staff','nonstaff'] },
        loadComponent: () => import('./features/shared/my-appraisal/my-appraisal.component').then(m => m.MyAppraisalComponent),
      },
      {
        path: 'appraisal/view/:appraisalId',
        component: AppraisalViewComponent,

      },
      {
        path: 'my/plan/:appraisalId',
        canActivate: [roleGuard], data: { roles: ['staff','nonstaff'] },
        loadComponent: () => import('./features/shared/early-plan/early-plan.component').then(m => m.EarlyPlanComponent),
      },
      {
        path: 'score/start/:periodId',
        canActivate: [roleGuard], data: { roles: ['staff','nonstaff'] },
        resolve: { appraisalId: ensureAppraisalResolver },
        loadComponent: () => import('./features/shared/scoring-form/scoring-form.component').then(m => m.ScoringFormComponent),
      },
      {
        path: 'my-history',
        canActivate: [roleGuard], data: { roles: ['staff','nonstaff'] },
        component: MyHistoryComponent,
      },

      // ===== SUPERIOR PAGES  =====
      {
        path: 'superior/review',
        canActivate: [roleGuard], data: { roles: ['direct_superior'] },
        loadComponent: () => import('./features/superior/review-list/review-list.component').then(m => m.ReviewListComponent),
      },
      {
        path: 'superior/scoring/:appraisalId',
        canActivate: [roleGuard], data: { roles: ['direct_superior'] },
        loadComponent: () => import('./features/superior/scoring-form/scoring-form.component').then(m => m.ScoringFormComponent),
      },
      {
        path: 'superior/history',
        canActivate: [roleGuard], data: { roles: ['direct_superior'] },
        component: SuperiorHistoryComponent,
      },
      {
        path: 'superior/planreview/:appraisalId',
        canActivate: [roleGuard], data: { roles: ['direct_superior'] },
        component: PlanReviewComponent,
      },

      // ===== PLUSONE PAGES  =====
      {
        path: 'plusone/reviews',
        canActivate: [roleGuard], data: { roles: ['superior_plus_one'] },
        loadComponent: () => import('./features/plusone/review-list.component').then(m => m.ReviewListComponent),
      },
      {
        path: 'plusone/planreview/:appraisalId',
        canActivate: [roleGuard], data: { roles: ['superior_plus_one'] },
        loadComponent: () => import('./features/plusone/plusone-review.component').then(m => m.PlusoneReviewComponent),
      },
      {
        path: 'plusone/scoring/:appraisalId',
        canActivate: [roleGuard], data: { roles: ['superior_plus_one'] },
        loadComponent: () => import('./features/plusone/scoring-form/plusone-scoring.component').then(m => m.PlusOneScoringComponent),
      },
      {
        path: 'plusone/history',
        canActivate: [roleGuard], data: { roles: ['superior_plus_one'] },
        component: PlusoneHistoryComponent,
      },

      // ===== ADMIN PAGES  =====
      {
        path: 'admin',
        canActivate: [roleGuard], data: { roles: ['admin'] }, // Protect the whole admin section
        children: [
          { path: '', redirectTo: 'dashboard', pathMatch: 'full' },
          // Admin Main Pages
          { path: 'dashboard', component: AdminDashboardComponent },
          { path: 'users', component: AdminUsersComponent },
          { path: 'periods', component: AdminPeriodsComponent },
          { path: 'templates', component: AdminTemplatesComponent },
          { path: 'templates/:templateId/build', component: TemplateBuilderComponent },
          { path: 'progress', component: AdminProgressComponent },
          // RBAC Config Pages
          { path: 'rbac/roles', component: RolesComponent },
          { path: 'org-structure', component: OrgStructureComponent },
          // Workflow Config Pages
          { path: 'workflow/stages', component: StageListComponent },
          { path: 'workflow/edges', component: EdgeListComponent },
          { path: 'workflow/actors', component: ActorMatrixComponent }, // Ensure this component exists and is imported
          { path: 'workflow/binding', component: BindingListComponent },
          { path: 'workflow/guards', component: GuardsComponent },
          { path: 'workflow/tester', component: StageTesterComponent },
          { path: 'workflow/audit', component: AuditLogComponent },
        ]
      },

      {
        path: 'review/list',
        canActivate: [roleGuard],
        data: { roles: ['deptHead', 'groupHead','cLevel', 'admin'] },
        component: ReviewListComponent,
      },
      {
        path: 'review/form/:appraisalId',
        canActivate: [roleGuard],
        data: { roles: ['deptHead', 'groupHead','cLevel', 'admin'] },
        component: ReviewFormComponent,
      },
      {
        path: 'review/planreview/:appraisalId',
        canActivate: [roleGuard], data: { roles: ['deptHead', 'groupHead','cLevel', 'admin'] },
        component: PlanReviewComponent,
      },
      {
        path: 'review/history',
        canActivate: [roleGuard],
        data: { roles: ['deptHead', 'groupHead','cLevel', 'admin'] },
        component: HistoryListComponent,
      },
      {
        path: 'admin/nonstaff', canActivate: [roleGuard],
        data: { roles: ['admin', 'admin_dept'] }, component: AdminNonStaffComponent ,
      }


    ],
  }, // End of App Shell route

  { path: '**', redirectTo: 'dashboard' },
];
