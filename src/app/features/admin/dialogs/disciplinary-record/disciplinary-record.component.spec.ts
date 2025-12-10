import { ComponentFixture, TestBed } from '@angular/core/testing';

import { DisciplinaryRecordComponent } from './disciplinary-record.component';

describe('DisciplinaryRecordComponent', () => {
  let component: DisciplinaryRecordComponent;
  let fixture: ComponentFixture<DisciplinaryRecordComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [DisciplinaryRecordComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(DisciplinaryRecordComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
