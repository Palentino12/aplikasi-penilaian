import { ComponentFixture, TestBed } from '@angular/core/testing';

import { AppraisalViewComponent } from './appraisal-view.component';

describe('AppraisalViewComponent', () => {
  let component: AppraisalViewComponent;
  let fixture: ComponentFixture<AppraisalViewComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AppraisalViewComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(AppraisalViewComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
