import { Component, signal, computed, inject, Input, Output, EventEmitter, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { RouterLink, RouterLinkActive } from '@angular/router';
import { RolesService, RoleName } from '../../core/roles.service';
import { Subscription } from 'rxjs';

// Definisikan struktur menu statis
interface MenuItem {
  label: string;
  path: string;
  icon?: string; // Opsional
  requiredRoles?: RoleName[]; // Peran yang diperlukan untuk melihat menu ini
}

interface MenuGroup {
  name: string;
  items: MenuItem[];
  requiredRoles?: RoleName[]; // Peran yang diperlukan untuk melihat grup ini
}

@Component({
  selector: 'app-sidebar',
  standalone: true,
  imports: [CommonModule, RouterLink, RouterLinkActive],
  templateUrl: './sidebar.component.html',
  styleUrls: ['./sidebar.component.scss'],
})
export class SidebarComponent implements OnInit {
  @Input() collapsed = false;
  @Output() collapsedChange = new EventEmitter<boolean>();
  @Input() hidden = false;

  appTitle = 'PAP';

  private rolesService = inject(RolesService);
  readonly allMenus: MenuGroup[] = [
    {
      name: 'Main',
      items: [
        { label: 'Home', path: '/dashboard', requiredRoles: ['visitor','staff', 'nonstaff', 'direct_superior', 'superior_plus_one', 'admin'] },
        { label: 'Admin Dashboard', path: '/admin/dashboard', requiredRoles: ['admin'] },
        { label: 'My Appraisal', path: '/my-appraisal', requiredRoles: ['staff', 'nonstaff'] },
        { label: 'My History', path: '/my-history', requiredRoles: ['staff', 'nonstaff'] },
      ]
    },
    {
      name: 'Management Review',
      requiredRoles: ['deptHead', 'groupHead','cLevel'],
      items: [
        { label: 'Pending Reviews', path: '/review/list', requiredRoles: ['deptHead', 'groupHead', 'cLevel'] },
        { label: 'Report Archive', path: '/review/history', requiredRoles: ['deptHead', 'groupHead', 'cLevel'] },
      ]
    },
    {
      name: 'Superior (+1) Tasks',
      requiredRoles: ['superior_plus_one'],
      items: [
        { label: 'Subordinate Review (+1)', path: '/plusone/reviews', requiredRoles: ['superior_plus_one'] },
        { label: 'Subordinate History (+1)', path: '/plusone/history', requiredRoles: ['superior_plus_one'] },
      ]
    },
    {
      name: 'Superior Tasks',
      requiredRoles: ['direct_superior'],
      items: [
        { label: 'Subordinate Review', path: '/superior/review', requiredRoles: ['direct_superior'] },
        { label: 'Subordinate History', path: '/superior/history', requiredRoles: ['direct_superior'] },
      ]
    },
    {
      name: 'Appraisal Config',
      requiredRoles: ['admin'],
      items: [
        { label: 'Periods', path: '/admin/periods' },
        { label: 'Templates', path: '/admin/templates' },
        { label: 'Progress', path: '/admin/progress' },
      ]
    },
    {
      name: 'Report',
      items: [
        { label: 'Final Review', path: '/review/list', requiredRoles: ['admin'] },
        { label: 'Report Archive', path: '/review/history', requiredRoles: ['admin'] },
        { label: 'Disciplinary Report', path: '/admin/nonstaff', requiredRoles: ['admin', 'admin_dept'] },
      ]
    },
    {
      name: 'Users',
      requiredRoles: ['admin'],
      items: [
        { label: 'Users & Roles', path: '/admin/users' },
        { label: 'Roles Definition', path: '/admin/rbac/roles' },
        { label: 'Structure', path: '/admin/org-structure' },
      ]
    },
    {
      name: 'Workflow Config',
      requiredRoles: ['admin'],
      items: [
        { label: 'Stages', path: '/admin/workflow/stages' },
        { label: 'Edges (Transitions)', path: '/admin/workflow/edges' },
        { label: 'Actors (Access)', path: '/admin/workflow/actors' },
        { label: 'Period Binding', path: '/admin/workflow/binding' },
        { label: 'Guards Catalog', path: '/admin/workflow/guards' },
        { label: 'Workflow Tester', path: '/admin/workflow/tester' },
        { label: 'Workflow Audit', path: '/admin/workflow/audit' },
      ]
    }
  ];

  // Menu yang akan ditampilkan setelah difilter berdasarkan role
  readonly visibleMenus = signal<MenuGroup[]>([]);
  // State expand/collapse per group
  readonly openGroups = signal<Record<string, boolean>>({'Main': true}); // Buka 'Main' default

  private roleCheckSubscription: Subscription | null = null;

  async ngOnInit() {
    await this.updateVisibleMenus();
  }

  ngOnDestroy() {
    this.roleCheckSubscription?.unsubscribe();
  }

  // Fungsi untuk memfilter menu berdasarkan role saat ini
  async updateVisibleMenus() {
    const myRoles = await this.rolesService.myRoles();
    const filteredGroups: MenuGroup[] = [];

    for (const group of this.allMenus) {
      // Cek apakah user punya role yang dibutuhkan untuk melihat grup
      const canViewGroup = !group.requiredRoles || group.requiredRoles.length === 0 || myRoles.some(r => group.requiredRoles!.includes(r));

      if (canViewGroup) {
        const visibleItems = group.items.filter(item => {
          // Cek apakah user punya role yang dibutuhkan untuk melihat item
          return !item.requiredRoles || item.requiredRoles.length === 0 || myRoles.some(r => item.requiredRoles!.includes(r));
        });

        // Hanya tambahkan grup jika ada item yang bisa dilihat
        if (visibleItems.length > 0) {
          filteredGroups.push({ ...group, items: visibleItems });
        }
      }
    }
    this.visibleMenus.set(filteredGroups);
  }

  // Fungsi helper untuk template
  toggleGroup(name: string) {
    const cur = { ...this.openGroups() };
    cur[name] = !cur[name];
    this.openGroups.set(cur);
  }

  isOpen(name: string) { return !!this.openGroups()[name]; }

  toggleCollapse() {
    this.collapsed = !this.collapsed;
    this.collapsedChange.emit(this.collapsed);
  }
}
