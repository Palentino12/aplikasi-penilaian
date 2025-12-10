import { Component, signal, computed, inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { RouterOutlet } from '@angular/router';
import { SidebarComponent } from './sidebar.component';
import { NavbarComponent } from './navbar.component';
import { FooterComponent } from './footer.component';
import { BreakpointObserver, Breakpoints } from '@angular/cdk/layout';

@Component({
  selector: 'app-shell',
  standalone: true,
  imports: [
    CommonModule,
    RouterOutlet,
    SidebarComponent,
    NavbarComponent,
    FooterComponent,
  ],
  templateUrl: './app-shell.component.html',
  styleUrls: ['./app-shell.component.scss'],
})
export class AppShellComponent {
  isCollapsed = signal(false);
  isHandset = signal(false);
  mobileClosed = true;
  toggle = () => (this.mobileClosed = !this.mobileClosed);

  private bp = inject(BreakpointObserver);

  constructor() {
    this.bp.observe([Breakpoints.Handset]).subscribe((r) => {
      this.isHandset.set(r.matches);
      this.mobileClosed = r.matches;
    });
  }
}
