import { ComponentFixture, TestBed } from '@angular/core/testing';

import { AdminPeriodsComponent } from './admin-periods.component';

describe('AdminPeriodsComponent', () => {
  let component: AdminPeriodsComponent;
  let fixture: ComponentFixture<AdminPeriodsComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminPeriodsComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(AdminPeriodsComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
