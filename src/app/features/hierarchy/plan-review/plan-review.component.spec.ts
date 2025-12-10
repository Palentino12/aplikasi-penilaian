import { ComponentFixture, TestBed } from '@angular/core/testing';

import { PlanReviewComponent } from './plan-review.component';

describe('PlanReviewComponent', () => {
  let component: PlanReviewComponent;
  let fixture: ComponentFixture<PlanReviewComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [PlanReviewComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(PlanReviewComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
