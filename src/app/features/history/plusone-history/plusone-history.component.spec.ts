import { ComponentFixture, TestBed } from '@angular/core/testing';

import { PlusoneHistoryComponent } from './plusone-history.component';

describe('PlusoneHistoryComponent', () => {
  let component: PlusoneHistoryComponent;
  let fixture: ComponentFixture<PlusoneHistoryComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [PlusoneHistoryComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(PlusoneHistoryComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
