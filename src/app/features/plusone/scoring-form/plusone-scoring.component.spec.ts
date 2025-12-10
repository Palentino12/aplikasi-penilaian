import { ComponentFixture, TestBed } from '@angular/core/testing';

import { PlusoneScoringComponent } from './plusone-scoring.component';

describe('PlusoneScoringComponent', () => {
  let component: PlusoneScoringComponent;
  let fixture: ComponentFixture<PlusoneScoringComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [PlusoneScoringComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(PlusoneScoringComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
