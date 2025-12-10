import { ComponentFixture, TestBed } from '@angular/core/testing';

import { PlusoneReviewComponent } from './plusone-review.component';

describe('PlusoneReviewComponent', () => {
  let component: PlusoneReviewComponent;
  let fixture: ComponentFixture<PlusoneReviewComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [PlusoneReviewComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(PlusoneReviewComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
