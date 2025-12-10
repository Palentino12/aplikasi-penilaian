import { ComponentFixture, TestBed } from '@angular/core/testing';

import { EarlyPlanComponent } from './early-plan.component';

describe('EarlyPlanComponent', () => {
  let component: EarlyPlanComponent;
  let fixture: ComponentFixture<EarlyPlanComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [EarlyPlanComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(EarlyPlanComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
