{ EE4401E / Group 12 / Gimbal v4 - step 01. Run CreateSymbols.
  Inputs  : original 00_LibReport.tsv and Libraries\Altium-Libraly.
  Outputs : Gimbal_Project.SchLib and 01_SymbolReport.tsv in the root.
  No source library is modified. No SchDoc or wire is made here.
  See 01_HuongDan.md for execution and inspection.

  Approved revisions to v4:
    U1 TPS26631PWPR (TI SLVSE94G, Fig. 5-2 and pin functions).
    MODE 12 floating for latch-off. SHDN 13 floating. EP 21 to PGND.
    J1 AMASS XT30PW Right Angle: pin 1 GND- / PGND, pin 2 VCC+ / VIN_RAW.
  The actual nets and No-ERC markers belong to step 04.
}

Const
    Project01 = 'Gimbal_Schematic_Automation.PrjScr';
    Scan01    = '00_LibReport.tsv';
    Source01  = 'Libraries\Altium-Libraly\';
    Library01 = 'Gimbal_Project.SchLib';
    Report01  = '01_SymbolReport.tsv';
    Jack01    = 'AMASS XT30PW Right Angle';
    Fet01     = 'FET BSS138';
    Tvs01     = 'TVS SMBJ Unidirectional';
    Tab01     = #9;
    NL01      = #13#10;

Function Root01(ProjectName : String) : WideString;
Var
    WS : IWorkspace;
    Prj : IProject;
    Pick : TOpenDialog;
    I, Matches : Integer;
    Path, Folder : WideString;
Begin
    Result := '';
    Matches := 0;
    Folder := '';
    Try
        WS := GetWorkspace;
        If WS <> Nil Then
            For I := 0 To WS.DM_ProjectCount - 1 Do
            Begin
                Prj := WS.DM_Projects(I);
                If Prj <> Nil Then
                Begin
                    Path := Prj.DM_ProjectFullPath;
                    If SameText(ExtractFileName(Path), ProjectName) Then
                    Begin
                        Folder := ExtractFilePath(Path);
                        Matches := Matches + 1;
                    End;
                End;
            End;
    Except
        Matches := 0;
    End;
    If Matches = 1 Then
    Begin
        Path := ExtractFilePath(Copy(Folder, 1, Length(Folder) - 1));
        If FileExists(Path + Scan01) Then
        Begin
            Result := Path;
            Exit;
        End;
    End;
    Pick := TOpenDialog.Create(Nil);
    Try
        Pick.Title := 'Step 01 - Select the original ' + Scan01;
        Pick.Filter := 'Step 00 report|' + Scan01;
        Pick.FileName := Scan01;
        If Not Pick.Execute Then Exit;
        If SameText(ExtractFileName(Pick.FileName), Scan01) Then
            Result := ExtractFilePath(Pick.FileName);
    Finally
        Pick.Free;
    End;
End;

Function Field01(Var S : WideString) : WideString;
Var
    K : Integer;
Begin
    K := Pos(Tab01, S);
    If K = 0 Then Raise('Incomplete TSV row');
    Result := Copy(S, 1, K - 1);
    S := Copy(S, K + 1, Length(S));
End;

Function Id01(Ref : WideString; Part : Integer; Num, PinName : WideString) : WideString;
Begin
    Result := Ref + Tab01 + IntToStr(Part) + Tab01 + Num + Tab01 + PinName;
End;

Procedure RequirePin01(Expected : TStringList; Ref, Num, PinName : WideString);
Begin
    If Expected.IndexOf(Id01(Ref, 1, Num, PinName)) < 0 Then
        Raise('Required source pin differs');
End;

Procedure ReadScan01(Path : WideString; Need, Expected : TStringList; Var Stage : WideString);
Var
    Rows : TStringList;
    Line, Kind, F, Ref, Num, PinName, S, Key : WideString;
    I, Pass, OffCount : Integer;
Begin
    Rows := TStringList.Create;
    Try
        Stage := 'Read unchanged ' + Path;
        Rows.LoadFromFile(Path);
        If Rows.Count <> 12401 Then Raise('Unexpected input size');
        If Pos('Kind' + Tab01 + 'SchLib' + Tab01 + 'LibReference' + Tab01,
               Rows.Strings[0]) <> 1 Then Raise('Unexpected header');
        Line := Rows.Strings[Rows.Count - 1];
        If (Pos('SUMMARY' + Tab01, Line) <> 1) Or
           (Pos(Tab01 + 'OK   Files=19   Symbols=1886   Pins=12399   OFF_GRID=5487   Errors=0   ', Line) = 0)
           Then Raise('Unexpected step 00 summary');

        { Pass 2 includes ON_GRID pins of partially off-grid symbols too. }
        OffCount := 0;
        For Pass := 1 To 2 Do
            For I := 1 To Rows.Count - 2 Do
            Begin
                Line := Rows.Strings[I];
                Kind := Field01(Line);
                If Kind <> 'PIN' Then Raise('Expected a PIN row');
                F := UpperCase(Field01(Line));
                Ref := Field01(Line);
                Key := F + Tab01 + Ref;
                If Pass = 1 Then
                Begin
                    If Pos(Tab01 + 'OFF_GRID' + Tab01, Line) > 0 Then
                    Begin
                        OffCount := OffCount + 1;
                        If (F <> 'IC.SCHLIB') And (F <> 'MODULE.SCHLIB') Then
                            Need.Add(Key);
                    End;
                End
                Else If Need.IndexOf(Key) >= 0 Then
                Begin
                    S := Field01(Line);
                    Num := Field01(Line);
                    PinName := Field01(Line);
                    S := Field01(Line);
                    Expected.Add(Id01(Ref, StrToInt(S), Num, PinName));
                End;
                If (Pass = 1) And (F = 'CONNECTOR.SCHLIB') And (Ref = Jack01) Then
                    Need.Add(Key);
            End;
        Stage := 'Check step 00 selection, J1, Q2 and D1';
        If (Need.Count <> 1083) Or (Expected.Count <> 3274) Or (OffCount <> 5487) Then
            Raise('Source selection changed');
        RequirePin01(Expected, Jack01, '1', 'GND-');
        RequirePin01(Expected, Jack01, '2', 'VCC+');
        RequirePin01(Expected, Fet01, '1', 'G');
        RequirePin01(Expected, Fet01, '2', 'S');
        RequirePin01(Expected, Fet01, '3', 'D');
        RequirePin01(Expected, Tvs01, '1', 'A');
        RequirePin01(Expected, Tvs01, '2', 'K');
        Expected.Add(Id01('BSS138', 1, '1', 'G'));
        Expected.Add(Id01('BSS138', 1, '2', 'S'));
        Expected.Add(Id01('BSS138', 1, '3', 'D'));
        Expected.Add(Id01('SMBJ26A', 1, '1', 'A'));
        Expected.Add(Id01('SMBJ26A', 1, '2', 'K'));
    Finally
        Rows.Free;
    End;
End;

Function Grid01(N : Integer) : TCoord;
Begin
    Result := MilsToCoord(100 * N);
End;

Procedure End01(P : ISch_Pin; Var X, Y : TCoord);
Begin
    X := P.Location.X;
    Y := P.Location.Y;
    Case P.Orientation Of
        eRotate0   : X := X + P.PinLength;
        eRotate90  : Y := Y + P.PinLength;
        eRotate180 : X := X - P.PinLength;
        eRotate270 : Y := Y - P.PinLength;
    Else
        Raise('Unknown orientation');
    End;
End;

Function NewPart01(Ref, Prefix, Info : WideString) : ISch_Component;
Var
    C : ISch_Component;
Begin
    C := SchServer.SchObjectFactory(eSchComponent, eCreate_Default);
    If C = Nil Then Raise('Cannot make component');
    C.CurrentPartID := 1;
    C.DisplayMode := 0;
    C.LibReference := Ref;
    C.ComponentDescription := Info;
    C.Designator.Text := Prefix;
    C.Comment.Text := Ref;
    C.Designator.IsHidden := False;
    C.Comment.IsHidden := False;
    Result := C;
End;

Procedure Caption01(C : ISch_Component; LeftX, TopY, BottomY : Integer);
Begin
    C.Designator.Autoposition := False;
    C.Comment.Autoposition := False;
    C.Designator.Location := Point(Grid01(LeftX), Grid01(TopY + 1));
    C.Comment.Location := Point(Grid01(LeftX), Grid01(BottomY - 2));
End;

Procedure Box01(C : ISch_Component; Part, HalfW, TopY, BottomY : Integer);
Var
    R : ISch_Rectangle;
Begin
    R := SchServer.SchObjectFactory(eRectangle, eCreate_Default);
    If R = Nil Then Raise('Cannot make body');
    R.OwnerPartId := Part;
    R.OwnerPartDisplayMode := 0;
    R.Location := Point(Grid01(-HalfW), Grid01(BottomY));
    R.Corner := Point(Grid01(HalfW), Grid01(TopY));
    R.LineWidth := eSmall;
    R.Color := $800000;
    R.AreaColor := $DFFFFF;
    R.IsSolid := True;
    C.AddSchObject(R);
End;

Procedure AddPin01(C : ISch_Component; Part : Integer; Num, PinName : WideString;
                   Kind, X, Y : Integer);
Var
    P : ISch_Pin;
Begin
    P := SchServer.SchObjectFactory(ePin, eCreate_Default);
    If P = Nil Then Raise('Cannot make pin');
    P.OwnerPartId := Part;
    P.OwnerPartDisplayMode := 0;
    P.Designator := Num;
    P.Name := PinName;
    P.Electrical := Kind;
    P.IsHidden := False;
    P.ShowName := True;
    P.ShowDesignator := True;
    P.PinLength := Grid01(2);
    If X < 0 Then P.Orientation := eRotate180 Else P.Orientation := eRotate0;
    P.Location := Point(Grid01(X), Grid01(Y));
    P.Color := $000080;
    C.AddSchObject(P);
End;

Procedure Pin01(C : ISch_Component; Expected : TStringList; Num : Integer;
                PinName : String; Kind, X, Y : Integer);
Begin
    Expected.Add(Id01(C.LibReference, 1, IntToStr(Num), PinName));
    AddPin01(C, 1, IntToStr(Num), PinName, Kind, X, Y);
End;

Procedure Register01(Lib : ISch_Lib; C : ISch_Component; Names : TStringList);
Begin
    If Names.IndexOf(C.LibReference) >= 0 Then Raise('Duplicate library reference');
    Names.Add(C.LibReference);
    { SchLib registration uses AddSchComponent once per symbol. }
    Lib.AddSchComponent(C);
    SchServer.RobotManager.SendMessage(Nil, c_BroadCast, SCHM_PrimitiveRegistration,
                                       C.I_ObjectAddress);
End;

{ Body locations are grid units. Pin X is the end at the body. The
  electrical connection is a further two units away from the body. }
Procedure Devices01(Lib : ISch_Lib; Names, Expected : TStringList;
                    Var First : ISch_Component; Var Stage : WideString);
Var
    C : ISch_Component;
Begin
    Stage := 'Build U1 / TPS26631PWPR';
    C := NewPart01('TPS26631PWPR', 'U?', '20-pin PWP + EP. MODE 12 open (latch-off), SHDN 13 open.');
    Box01(C, 1, 8, 15, -15);
    Caption01(C, -8, 15, -15);
    { Left }
    Pin01(C, Expected, 1, 'IN', eElectricPower, -8, 13);
    Pin01(C, Expected, 2, 'IN', eElectricPower, -8, 11);
    Pin01(C, Expected, 3, 'IN', eElectricPower, -8, 9);
    Pin01(C, Expected, 6, 'IN_SYS', eElectricPower, -8, 5);
    Pin01(C, Expected, 4, 'B_GATE', eElectricOutput, -8, 3);
    Pin01(C, Expected, 5, 'DRV', eElectricOutput, -8, 1);
    Pin01(C, Expected, 7, 'UVLO', eElectricInput, -8, -3);
    Pin01(C, Expected, 8, 'OVP', eElectricInput, -8, -5);
    Pin01(C, Expected, 12, 'MODE', eElectricInput, -8, -9);
    Pin01(C, Expected, 13, 'SHDN', eElectricInput, -8, -11);
    { Right }
    Pin01(C, Expected, 18, 'OUT', eElectricPower, 8, 13);
    Pin01(C, Expected, 19, 'OUT', eElectricPower, 8, 11);
    Pin01(C, Expected, 20, 'OUT', eElectricPower, 8, 9);
    Pin01(C, Expected, 16, 'PGTH', eElectricInput, 8, 5);
    Pin01(C, Expected, 17, 'PGOOD', eElectricOpenCollector, 8, 3);
    Pin01(C, Expected, 15, 'FLT', eElectricOpenCollector, 8, 1);
    Pin01(C, Expected, 14, 'IMON', eElectricOutput, 8, -3);
    Pin01(C, Expected, 11, 'ILIM', eElectricIO, 8, -5);
    Pin01(C, Expected, 10, 'dVdT', eElectricIO, 8, -7);
    Pin01(C, Expected, 9, 'GND', eElectricPower, 8, -11);
    Pin01(C, Expected, 21, 'EP', eElectricPower, 8, -13);
    Register01(Lib, C, Names);
    First := C;

    Stage := 'Build Q1 / CSD19537Q3';
    C := NewPart01('CSD19537Q3', 'Q?', 'N-channel MOSFET. S 1-3 to IN_SYS, D 5-8 to EFUSE_IN.');
    Box01(C, 1, 5, 6, -6);
    Caption01(C, -5, 6, -6);
    { Left }
    Pin01(C, Expected, 1, 'S', eElectricPassive, -5, 4);
    Pin01(C, Expected, 2, 'S', eElectricPassive, -5, 2);
    Pin01(C, Expected, 3, 'S', eElectricPassive, -5, 0);
    Pin01(C, Expected, 4, 'G', eElectricInput, -5, -4);
    { Right }
    Pin01(C, Expected, 5, 'D', eElectricPassive, 5, 4);
    Pin01(C, Expected, 6, 'D', eElectricPassive, 5, 2);
    Pin01(C, Expected, 7, 'D', eElectricPassive, 5, 0);
    Pin01(C, Expected, 8, 'D', eElectricPassive, 5, -2);
    Register01(Lib, C, Names);

    Stage := 'Build U2 / LMR51420XDDCR';
    C := NewPart01('LMR51420XDDCR', 'U?', 'Synchronous buck regulator');
    Box01(C, 1, 5, 5, -5);
    Caption01(C, -5, 5, -5);
    { Left }
    Pin01(C, Expected, 3, 'VIN', eElectricPower, -5, 3);
    Pin01(C, Expected, 5, 'EN', eElectricInput, -5, 1);
    Pin01(C, Expected, 1, 'GND', eElectricPower, -5, -3);
    { Right }
    Pin01(C, Expected, 6, 'CB', eElectricInput, 5, 3);
    Pin01(C, Expected, 2, 'SW', eElectricOutput, 5, 1);
    Pin01(C, Expected, 4, 'FB', eElectricInput, 5, -3);
    Register01(Lib, C, Names);

    Stage := 'Build U3 / TLV75533PDBVR';
    C := NewPart01('TLV75533PDBVR', 'U?', '3.3 V digital supply');
    Box01(C, 1, 5, 4, -4);
    Caption01(C, -5, 4, -4);
    { Left }
    Pin01(C, Expected, 1, 'IN', eElectricPower, -5, 2);
    Pin01(C, Expected, 3, 'EN', eElectricInput, -5, 0);
    Pin01(C, Expected, 2, 'GND', eElectricPower, -5, -2);
    { Right }
    Pin01(C, Expected, 5, 'OUT', eElectricPower, 5, 2);
    Pin01(C, Expected, 4, 'NC', eElectricPassive, 5, -2);
    Register01(Lib, C, Names);

    Stage := 'Build U4 / TPS7A2033PDBVR';
    C := NewPart01('TPS7A2033PDBVR', 'U?', '3.3 V analog supply');
    Box01(C, 1, 5, 4, -4);
    Caption01(C, -5, 4, -4);
    { Left }
    Pin01(C, Expected, 1, 'IN', eElectricPower, -5, 2);
    Pin01(C, Expected, 3, 'EN', eElectricInput, -5, 0);
    Pin01(C, Expected, 2, 'GND', eElectricPower, -5, -2);
    { Right }
    Pin01(C, Expected, 5, 'OUT', eElectricPower, 5, 2);
    Pin01(C, Expected, 4, 'NC', eElectricPassive, 5, -2);
    Register01(Lib, C, Names);

    Stage := 'Build U5 / STM32G474VET6';
    C := NewPart01('STM32G474VET6', 'U?', 'LQFP100. Supply, clock, debug, HMI, drives, ADC and SPI. No VCAP.');
    Box01(C, 1, 11, 61, -61);
    Caption01(C, -11, 61, -61);
    { Left }
    Pin01(C, Expected, 6, 'VBAT', eElectricPower, -11, 59);
    Pin01(C, Expected, 24, 'VDD', eElectricPower, -11, 57);
    Pin01(C, Expected, 49, 'VDD', eElectricPower, -11, 55);
    Pin01(C, Expected, 64, 'VDD', eElectricPower, -11, 53);
    Pin01(C, Expected, 75, 'VDD', eElectricPower, -11, 51);
    Pin01(C, Expected, 100, 'VDD', eElectricPower, -11, 49);
    Pin01(C, Expected, 23, 'VSS', eElectricPower, -11, 45);
    Pin01(C, Expected, 48, 'VSS', eElectricPower, -11, 43);
    Pin01(C, Expected, 63, 'VSS', eElectricPower, -11, 41);
    Pin01(C, Expected, 74, 'VSS', eElectricPower, -11, 39);
    Pin01(C, Expected, 99, 'VSS', eElectricPower, -11, 37);
    Pin01(C, Expected, 37, 'VDDA', eElectricPower, -11, 33);
    Pin01(C, Expected, 36, 'VREF+', eElectricPower, -11, 31);
    Pin01(C, Expected, 35, 'VSSA', eElectricPower, -11, 29);
    Pin01(C, Expected, 12, 'PF0-OSC_IN', eElectricIO, -11, 25);
    Pin01(C, Expected, 13, 'PF1-OSC_OUT', eElectricIO, -11, 23);
    Pin01(C, Expected, 14, 'PG10-NRST', eElectricIO, -11, 19);
    Pin01(C, Expected, 95, 'PB8-BOOT0', eElectricIO, -11, 17);
    Pin01(C, Expected, 76, 'PA13', eElectricIO, -11, 13);
    Pin01(C, Expected, 77, 'PA14', eElectricIO, -11, 11);
    Pin01(C, Expected, 90, 'PB3', eElectricIO, -11, 9);
    Pin01(C, Expected, 72, 'PA11', eElectricIO, -11, 5);
    Pin01(C, Expected, 73, 'PA12', eElectricIO, -11, 3);
    Pin01(C, Expected, 70, 'PA9', eElectricIO, -11, 1);
    Pin01(C, Expected, 71, 'PA10', eElectricIO, -11, -1);
    Pin01(C, Expected, 30, 'PC4', eElectricIO, -11, -5);
    Pin01(C, Expected, 31, 'PC5', eElectricIO, -11, -7);
    Pin01(C, Expected, 32, 'PB0', eElectricIO, -11, -9);
    Pin01(C, Expected, 91, 'PB4', eElectricIO, -11, -11);
    Pin01(C, Expected, 92, 'PB5', eElectricIO, -11, -13);
    Pin01(C, Expected, 93, 'PB6', eElectricIO, -11, -15);
    Pin01(C, Expected, 60, 'PD13', eElectricIO, -11, -19);
    Pin01(C, Expected, 61, 'PD14', eElectricIO, -11, -21);
    Pin01(C, Expected, 15, 'PC0', eElectricIO, -11, -23);
    Pin01(C, Expected, 3, 'PE4', eElectricIO, -11, -29);
    Pin01(C, Expected, 4, 'PE5', eElectricIO, -11, -31);
    Pin01(C, Expected, 5, 'PE6', eElectricIO, -11, -33);
    Pin01(C, Expected, 7, 'PC13', eElectricIO, -11, -35);
    Pin01(C, Expected, 8, 'PC14-OSC32_IN', eElectricIO, -11, -37);
    Pin01(C, Expected, 9, 'PC15-OSC32_OUT', eElectricIO, -11, -39);
    Pin01(C, Expected, 11, 'PF10', eElectricIO, -11, -41);
    Pin01(C, Expected, 16, 'PC1', eElectricIO, -11, -43);
    Pin01(C, Expected, 17, 'PC2', eElectricIO, -11, -45);
    Pin01(C, Expected, 18, 'PC3', eElectricIO, -11, -47);
    Pin01(C, Expected, 25, 'PA3', eElectricIO, -11, -49);
    Pin01(C, Expected, 26, 'PA4', eElectricIO, -11, -51);
    Pin01(C, Expected, 34, 'PB2', eElectricIO, -11, -53);
    Pin01(C, Expected, 41, 'PE10', eElectricIO, -11, -55);
    Pin01(C, Expected, 43, 'PE12', eElectricIO, -11, -57);
    Pin01(C, Expected, 45, 'PE14', eElectricIO, -11, -59);
    { Right }
    Pin01(C, Expected, 40, 'PE9', eElectricIO, 11, 59);
    Pin01(C, Expected, 42, 'PE11', eElectricIO, 11, 57);
    Pin01(C, Expected, 44, 'PE13', eElectricIO, 11, 55);
    Pin01(C, Expected, 46, 'PE15', eElectricIO, 11, 53);
    Pin01(C, Expected, 55, 'PD8', eElectricIO, 11, 51);
    Pin01(C, Expected, 65, 'PC6', eElectricIO, 11, 47);
    Pin01(C, Expected, 66, 'PC7', eElectricIO, 11, 45);
    Pin01(C, Expected, 67, 'PC8', eElectricIO, 11, 43);
    Pin01(C, Expected, 84, 'PD2', eElectricIO, 11, 41);
    Pin01(C, Expected, 56, 'PD9', eElectricIO, 11, 39);
    Pin01(C, Expected, 1, 'PE2', eElectricIO, 11, 35);
    Pin01(C, Expected, 2, 'PE3', eElectricIO, 11, 33);
    Pin01(C, Expected, 19, 'PF2', eElectricIO, 11, 31);
    Pin01(C, Expected, 10, 'PF9', eElectricIO, 11, 29);
    Pin01(C, Expected, 57, 'PD10', eElectricIO, 11, 27);
    Pin01(C, Expected, 58, 'PD11', eElectricIO, 11, 25);
    Pin01(C, Expected, 20, 'PA0', eElectricIO, 11, 21);
    Pin01(C, Expected, 21, 'PA1', eElectricIO, 11, 19);
    Pin01(C, Expected, 22, 'PA2', eElectricIO, 11, 17);
    Pin01(C, Expected, 27, 'PA5', eElectricIO, 11, 15);
    Pin01(C, Expected, 28, 'PA6', eElectricIO, 11, 13);
    Pin01(C, Expected, 29, 'PA7', eElectricIO, 11, 11);
    Pin01(C, Expected, 33, 'PB1', eElectricIO, 11, 9);
    Pin01(C, Expected, 38, 'PE7', eElectricIO, 11, 7);
    Pin01(C, Expected, 39, 'PE8', eElectricIO, 11, 5);
    Pin01(C, Expected, 51, 'PB12', eElectricIO, 11, 1);
    Pin01(C, Expected, 52, 'PB13', eElectricIO, 11, -1);
    Pin01(C, Expected, 53, 'PB14', eElectricIO, 11, -3);
    Pin01(C, Expected, 54, 'PB15', eElectricIO, 11, -5);
    Pin01(C, Expected, 50, 'PB11', eElectricIO, 11, -7);
    Pin01(C, Expected, 79, 'PC10', eElectricIO, 11, -11);
    Pin01(C, Expected, 80, 'PC11', eElectricIO, 11, -13);
    Pin01(C, Expected, 81, 'PC12', eElectricIO, 11, -15);
    Pin01(C, Expected, 78, 'PA15', eElectricIO, 11, -17);
    Pin01(C, Expected, 68, 'PC9', eElectricIO, 11, -19);
    Pin01(C, Expected, 85, 'PD3', eElectricIO, 11, -21);
    Pin01(C, Expected, 47, 'PB10', eElectricIO, 11, -27);
    Pin01(C, Expected, 59, 'PD12', eElectricIO, 11, -29);
    Pin01(C, Expected, 62, 'PD15', eElectricIO, 11, -31);
    Pin01(C, Expected, 69, 'PA8', eElectricIO, 11, -33);
    Pin01(C, Expected, 82, 'PD0', eElectricIO, 11, -35);
    Pin01(C, Expected, 83, 'PD1', eElectricIO, 11, -37);
    Pin01(C, Expected, 86, 'PD4', eElectricIO, 11, -39);
    Pin01(C, Expected, 87, 'PD5', eElectricIO, 11, -41);
    Pin01(C, Expected, 88, 'PD6', eElectricIO, 11, -43);
    Pin01(C, Expected, 89, 'PD7', eElectricIO, 11, -45);
    Pin01(C, Expected, 94, 'PB7', eElectricIO, 11, -47);
    Pin01(C, Expected, 96, 'PB9', eElectricIO, 11, -49);
    Pin01(C, Expected, 97, 'PE0', eElectricIO, 11, -51);
    Pin01(C, Expected, 98, 'PE1', eElectricIO, 11, -53);
    Register01(Lib, C, Names);

    Stage := 'Build U6-U8 / DRV8316CTRGFR';
    C := NewPart01('DRV8316CTRGFR', 'U?', 'Hardware interface, 40 pins + EP. Buck resistor mode.');
    Box01(C, 1, 9, 15, -16);
    Caption01(C, -9, 15, -16);
    { Left }
    Pin01(C, Expected, 27, 'INHA', eElectricInput, -9, 13);
    Pin01(C, Expected, 29, 'INHB', eElectricInput, -9, 12);
    Pin01(C, Expected, 31, 'INHC', eElectricInput, -9, 11);
    Pin01(C, Expected, 28, 'INLA', eElectricInput, -9, 9);
    Pin01(C, Expected, 30, 'INLB', eElectricInput, -9, 8);
    Pin01(C, Expected, 32, 'INLC', eElectricInput, -9, 7);
    Pin01(C, Expected, 21, 'DRVOFF', eElectricInput, -9, 5);
    Pin01(C, Expected, 23, 'nSLEEP', eElectricInput, -9, 4);
    Pin01(C, Expected, 22, 'nFAULT', eElectricOpenCollector, -9, 3);
    Pin01(C, Expected, 25, 'AVDD', eElectricPower, -9, 1);
    Pin01(C, Expected, 33, 'MODE', eElectricInput, -9, 0);
    Pin01(C, Expected, 34, 'SLEW', eElectricInput, -9, -1);
    Pin01(C, Expected, 35, 'OCP/SR', eElectricInput, -9, -2);
    Pin01(C, Expected, 36, 'GAIN', eElectricInput, -9, -3);
    Pin01(C, Expected, 37, 'VREF/ILIM', eElectricInput, -9, -5);
    Pin01(C, Expected, 40, 'SOA', eElectricOutput, -9, -6);
    Pin01(C, Expected, 39, 'SOB', eElectricOutput, -9, -7);
    Pin01(C, Expected, 38, 'SOC', eElectricOutput, -9, -8);
    Pin01(C, Expected, 2, 'AGND', eElectricPower, -9, -10);
    Pin01(C, Expected, 26, 'AGND', eElectricPower, -9, -11);
    Pin01(C, Expected, 41, 'EP', eElectricPower, -9, -12);
    Pin01(C, Expected, 1, 'NC', eElectricPassive, -9, -14);
    { Right }
    Pin01(C, Expected, 9, 'VM', eElectricPower, 9, 13);
    Pin01(C, Expected, 10, 'VM', eElectricPower, 9, 12);
    Pin01(C, Expected, 11, 'VM', eElectricPower, 9, 11);
    Pin01(C, Expected, 8, 'CP', eElectricPassive, 9, 9);
    Pin01(C, Expected, 7, 'CPH', eElectricPassive, 9, 8);
    Pin01(C, Expected, 6, 'CPL', eElectricPassive, 9, 7);
    Pin01(C, Expected, 13, 'OUTA', eElectricPower, 9, 5);
    Pin01(C, Expected, 14, 'OUTA', eElectricPower, 9, 4);
    Pin01(C, Expected, 16, 'OUTB', eElectricPower, 9, 2);
    Pin01(C, Expected, 17, 'OUTB', eElectricPower, 9, 1);
    Pin01(C, Expected, 19, 'OUTC', eElectricPower, 9, -1);
    Pin01(C, Expected, 20, 'OUTC', eElectricPower, 9, -2);
    Pin01(C, Expected, 12, 'PGND', eElectricPower, 9, -4);
    Pin01(C, Expected, 15, 'PGND', eElectricPower, 9, -5);
    Pin01(C, Expected, 18, 'PGND', eElectricPower, 9, -6);
    Pin01(C, Expected, 5, 'SW_BK', eElectricOutput, 9, -8);
    Pin01(C, Expected, 3, 'FB_BK', eElectricInput, 9, -10);
    Pin01(C, Expected, 4, 'GND_BK', eElectricPower, 9, -12);
    Pin01(C, Expected, 24, 'VSEL_BK', eElectricInput, 9, -13);
    Register01(Lib, C, Names);

    Stage := 'Build U9 / ICM-42688-P';
    C := NewPart01('ICM-42688-P', 'U?', 'SPI IMU. RESV 7 and CLKIN 9 to AGND.');
    Box01(C, 1, 10, 11, -11);
    Caption01(C, -10, 11, -11);
    { Left }
    Pin01(C, Expected, 12, 'AP_CS', eElectricInput, -10, 9);
    Pin01(C, Expected, 13, 'AP_SCLK', eElectricInput, -10, 7);
    Pin01(C, Expected, 1, 'AP_SDO/AD0', eElectricIO, -10, 5);
    Pin01(C, Expected, 14, 'AP_SDI', eElectricIO, -10, 3);
    Pin01(C, Expected, 4, 'INT1', eElectricOutput, -10, 1);
    Pin01(C, Expected, 2, 'RESV', eElectricPassive, -10, -3);
    Pin01(C, Expected, 3, 'RESV', eElectricPassive, -10, -5);
    Pin01(C, Expected, 10, 'RESV', eElectricPassive, -10, -7);
    Pin01(C, Expected, 11, 'RESV', eElectricPassive, -10, -9);
    { Right }
    Pin01(C, Expected, 5, 'VDDIO', eElectricPower, 10, 9);
    Pin01(C, Expected, 8, 'VDD', eElectricPower, 10, 7);
    Pin01(C, Expected, 6, 'GND', eElectricPower, 10, 3);
    Pin01(C, Expected, 7, 'RESV', eElectricPassive, 10, 1);
    Pin01(C, Expected, 9, 'CLKIN/FSYNC', eElectricInput, 10, -1);
    Register01(Lib, C, Names);

    Stage := 'Build U10-U12 / AS5047P-ATSM';
    C := NewPart01('AS5047P-ATSM', 'U?', 'SPI encoder. TEST to GND, VDD and VDD3V3 to +3V3_DIG.');
    Box01(C, 1, 7, 11, -11);
    Caption01(C, -7, 11, -11);
    { Left }
    Pin01(C, Expected, 1, 'CSn', eElectricInput, -7, 9);
    Pin01(C, Expected, 2, 'CLK', eElectricInput, -7, 7);
    Pin01(C, Expected, 3, 'MISO', eElectricHiZ, -7, 5);
    Pin01(C, Expected, 4, 'MOSI', eElectricInput, -7, 3);
    Pin01(C, Expected, 5, 'TEST', eElectricInput, -7, -1);
    Pin01(C, Expected, 13, 'GND', eElectricPower, -7, -3);
    { Right }
    Pin01(C, Expected, 11, 'VDD', eElectricPower, 7, 9);
    Pin01(C, Expected, 12, 'VDD3V3', eElectricPower, 7, 7);
    Pin01(C, Expected, 7, 'A', eElectricOutput, 7, 3);
    Pin01(C, Expected, 6, 'B', eElectricOutput, 7, 1);
    Pin01(C, Expected, 14, 'I', eElectricOutput, 7, -1);
    Pin01(C, Expected, 10, 'U', eElectricOutput, 7, -5);
    Pin01(C, Expected, 9, 'V', eElectricOutput, 7, -7);
    Pin01(C, Expected, 8, 'W', eElectricOutput, 7, -9);
    Register01(Lib, C, Names);

    Stage := 'Build D2 / USBLC6-2SC6';
    C := NewPart01('USBLC6-2SC6', 'D?', 'USB data protection. DP on 1/6, DM on 3/4.');
    Box01(C, 1, 6, 5, -5);
    Caption01(C, -6, 5, -5);
    { Left }
    Pin01(C, Expected, 1, 'I/O1', eElectricPassive, -6, 3);
    Pin01(C, Expected, 3, 'I/O2', eElectricPassive, -6, 1);
    Pin01(C, Expected, 2, 'GND', eElectricPower, -6, -3);
    { Right }
    Pin01(C, Expected, 6, 'I/O1', eElectricPassive, 6, 3);
    Pin01(C, Expected, 4, 'I/O2', eElectricPassive, 6, 1);
    Pin01(C, Expected, 5, 'VBUS', eElectricPower, 6, -3);
    Register01(Lib, C, Names);

    If (Names.Count <> 10) Or (Expected.Count <> 3499) Then
        Raise('Unexpected dedicated device count');
End;

{ A shared correction preserves all graphics. Choose the shift once per
  symbol so that a half-grid tie never stretches the pin spacing. }
Function Shift01(Src : ISch_Component; Var DX, DY : TCoord) : Boolean;
Var
    It : ISch_Iterator;
    P : ISch_Pin;
    Step, X, Y : TCoord;
    FirstPin : Boolean;
Begin
    Step := Grid01(1);
    FirstPin := True;
    Result := True;
    It := Src.SchIterator_Create;
    Try
        It.AddFilter_ObjectSet(MkSet(ePin));
        P := It.FirstSchObject;
        While P <> Nil Do
        Begin
            End01(P, X, Y);
            If FirstPin Then
            Begin
                DX := Round(X / Step) * Step - X;
                DY := Round(Y / Step) * Step - Y;
                FirstPin := False;
            End;
            If ((X + DX) Mod Step <> 0) Or ((Y + DY) Mod Step <> 0) Then
                Result := False;
            P := It.NextSchObject;
        End;
    Finally
        Src.SchIterator_Destroy(It);
    End;
    If FirstPin Then Raise('Source component has no pins');
End;

Procedure Translate01(Src, C : ISch_Component; DX, DY : TCoord);
Var
    It : ISch_Iterator;
    Obj, Clone : ISch_GraphicalObject;
    B : TCoordRect;
    Step : TCoord;
Begin
    { Copy only symbol drawing primitives and pins, never implementations. }
    It := Src.SchIterator_Create;
    Try
        It.AddFilter_ObjectSet(MkSet(ePin, eRectangle, eLine, eArc, eEllipticalArc,
                    eRoundRectangle, ePie, eEllipse, ePolygon, ePolyline, eBezier,
                    eLabel, eTextFrame, eSymbol));
        Obj := It.FirstSchObject;
        While Obj <> Nil Do
        Begin
            Clone := Obj.Replicate;
            If Clone = Nil Then Raise('Cannot copy drawing primitive');
            If Clone.I_ObjectAddress = Obj.I_ObjectAddress Then Raise('Copy not independent');
            If (DX <> 0) Or (DY <> 0) Then Clone.MoveByXY(DX, DY);
            C.AddSchObject(Clone);
            Obj := It.NextSchObject;
        End;
    Finally
        Src.SchIterator_Destroy(It);
    End;
    Step := Grid01(1);
    B := Src.BoundingRectangle_Full;
    Caption01(C, Round((B.Left + DX) / Step), Round((B.Top + DY) / Step) + 1,
              Round((B.Bottom + DY) / Step) - 1);
End;

{ Some pitches do not allow a common translation. Keep every pin number,
  name, electrical type and part ID. Lay out a fresh body for each part,
  including the multi-part connector. Never round individual pin endpoints
  onto one another. Dimensions below describe only schematic artwork. }
Procedure Rebuild01(Src, C : ISch_Component);
Var
    It : ISch_Iterator;
    P : ISch_Pin;
    Part, I, N, Widest, W, H, MaxW, MaxH, X, Y : Integer;
Begin
    MaxW := 0;
    MaxH := 0;
    For Part := 1 To Src.PartCountNoPart0 Do
    Begin
        It := Src.SchIterator_Create;
        Try
            It.AddFilter_ObjectSet(MkSet(ePin));
            N := 0;
            Widest := 0;
            P := It.FirstSchObject;
            While P <> Nil Do
            Begin
                If P.OwnerPartId = Part Then
                Begin
                    N := N + 1;
                    If Length(P.Name) > Widest Then Widest := Length(P.Name);
                    If P.IsHidden Or (P.OwnerPartDisplayMode <> 0) Then
                        Raise('Unsupported source display mode');
                End;
                P := It.NextSchObject;
            End;
            If N > 0 Then
            Begin
                W := 4 + (Widest * 3 + 3) Div 4;
                H := (N + 1) Div 2 + 1;
                If W > MaxW Then MaxW := W;
                If H > MaxH Then MaxH := H;
                Box01(C, Part, W, H, -H);
                I := 0;
                P := It.FirstSchObject;
                While P <> Nil Do
                Begin
                    If P.OwnerPartId = Part Then
                    Begin
                        X := -W;
                        If I Mod 2 = 1 Then X := W;
                        Y := H - 2 - 2 * (I Div 2);
                        AddPin01(C, Part, P.Designator, P.Name, P.Electrical, X, Y);
                        I := I + 1;
                    End;
                    P := It.NextSchObject;
                End;
            End;
        Finally
            Src.SchIterator_Destroy(It);
        End;
    End;
    Caption01(C, -MaxW, MaxH, -MaxH);
End;

Procedure Import01(Lib : ISch_Lib; Src : ISch_Component; Ref : WideString;
                   Names, Redrawn : TStringList; Var Stage : WideString);
Var
    C : ISch_Component;
    DX, DY : TCoord;
    Prefix, Info : WideString;
Begin
    Stage := 'Normalize ' + Ref;
    Prefix := Src.Designator.Text;
    Info := Src.ComponentDescription;
    If Ref = 'BSS138' Then
    Begin
        Prefix := 'Q?';
        Info := 'Q2: gate 1, source 2, drain 3';
    End;
    If Ref = 'SMBJ26A' Then
    Begin
        Prefix := 'D?';
        Info := 'D1: anode 1 to PGND, cathode 2 to EFUSE_IN';
    End;
    If Ref = Jack01 Then Info := 'J1: 1 GND- to PGND, 2 VCC+ to VIN_RAW';
    C := NewPart01(Ref, Prefix, Info);
    If Src.PartCountNoPart0 > 1 Then C.PartCountNoPart0 := Src.PartCountNoPart0;
    If Shift01(Src, DX, DY) Then
    Begin
        Stage := 'Copy and align primitives for ' + Ref;
        Translate01(Src, C, DX, DY);
    End
    Else
    Begin
        Stage := 'Redraw pin groups for ' + Ref;
        Rebuild01(Src, C);
        Redrawn.Add(Ref);
    End;
    Stage := 'Register ' + Ref;
    Register01(Lib, C, Names);
End;

Procedure SourceLibrary01(Path, FileKey : WideString; DestDoc : IServerDocument;
                          Dest : ISch_Lib; Need, Names, Redrawn : TStringList;
                          Var Stage : WideString);
Var
    Doc : IServerDocument;
    SrcLib : ISch_Lib;
    It : ISch_Iterator;
    C : ISch_Component;
    OpenedHere : Boolean;
    Key, Ref : WideString;
    K : Integer;
Begin
    Stage := 'Open source ' + Path;
    Doc := Client.GetDocumentByPath(Path);
    OpenedHere := Doc = Nil;
    If OpenedHere Then Doc := Client.OpenDocument('SCHLIB', Path);
    If Doc = Nil Then Raise('Source unavailable');
    Try
        If OpenedHere Then Client.ShowDocument(Doc);
        SrcLib := SchServer.GetSchDocumentByPath(Path);
        If SrcLib = Nil Then
        Begin
            Client.ShowDocument(Doc);
            SrcLib := SchServer.GetSchDocumentByPath(Path);
        End;
        If SrcLib = Nil Then Raise('No source library');
        If SrcLib.ObjectId <> eSchLib Then Raise('Wrong source type');
        If Doc.Modified Then Raise('Unsaved changes in source');
        Client.ShowDocument(DestDoc);
        Stage := 'Iterate ' + FileKey;
        It := SrcLib.SchLibIterator_Create;
        Try
            It.AddFilter_ObjectSet(MkSet(eSchComponent));
            SchServer.ProcessControl.PreProcess(Dest, '');
            Try
                C := It.FirstSchObject;
                While C <> Nil Do
                Begin
                    Ref := C.LibReference;
                    Key := FileKey + Tab01 + Ref;
                    K := Need.IndexOf(Key);
                    If K >= 0 Then
                    Begin
                        Import01(Dest, C, Ref, Names, Redrawn, Stage);
                        If (FileKey = 'TRANSISTOR.SCHLIB') And (Ref = Fet01) Then
                            Import01(Dest, C, 'BSS138', Names, Redrawn, Stage);
                        If (FileKey = 'DIODE.SCHLIB') And (Ref = Tvs01) Then
                            Import01(Dest, C, 'SMBJ26A', Names, Redrawn, Stage);
                        Need.Delete(K);
                    End;
                    C := It.NextSchObject;
                End;
            Finally
                SchServer.ProcessControl.PostProcess(Dest, '');
            End;
        Finally
            SrcLib.SchIterator_Destroy(It);
        End;
    Finally
        If OpenedHere Then Client.CloseDocument(Doc);
    End;
End;

Procedure Basics01(Folder : WideString; Doc : IServerDocument; Lib : ISch_Lib;
                   Need, Names, Redrawn : TStringList; Var Stage : WideString);
Var
    Files, Selected : TStringList;
    I : Integer;
    FileKey, S, Path : WideString;
Begin
    Files := TStringList.Create;
    Selected := TStringList.Create;
    Try
        Selected.Sorted := True;
        Selected.Duplicates := dupIgnore;
        For I := 0 To Need.Count - 1 Do
        Begin
            S := Need.Strings[I];
            Selected.Add(Field01(S));
        End;
        Stage := 'Find source libraries in ' + Folder;
        FindFiles(Folder, '*.SchLib', faAnyFile, True, Files);
        For I := 0 To Files.Count - 1 Do
        Begin
            Path := Files.Strings[I];
            If SameText(Copy(Path, 1, Length(Folder)), Folder) Then
                FileKey := UpperCase(Copy(Path, Length(Folder) + 1, Length(Path)))
            Else
            Begin
                FileKey := UpperCase(Path);
                Path := Folder + Path;
            End;
            If Selected.IndexOf(FileKey) >= 0 Then
                SourceLibrary01(Path, FileKey, Doc, Lib, Need, Names, Redrawn, Stage);
        End;
        If Need.Count > 0 Then
        Begin
            Stage := 'Missing source symbol ' + Need.Strings[0];
            Raise('Unresolved source symbols');
        End;
    Finally
        Selected.Free;
        Files.Free;
    End;
End;

Function PinNote01(Ref, Num : WideString) : WideString;
Begin
    { These are design intentions for later wiring, not measured nets. }
    Result := '';
    If Ref = Jack01 Then
    Begin
        If Num = '1' Then Result := 'J1 PGND';
        If Num = '2' Then Result := 'J1 VIN_RAW';
    End;
    If Ref = 'TPS26631PWPR' Then
    Begin
        Case StrToInt(Num) Of
            1, 2, 3    : Result := 'U1 EFUSE_IN';
            4          : Result := 'U1 B_GATE';
            5          : Result := 'U1 EFUSE_DRV';
            6          : Result := 'U1 IN_SYS';
            7          : Result := 'U1 R1 / R2';
            8          : Result := 'U1 R2 / R3';
            9, 21      : Result := 'U1 PGND';
            10         : Result := 'U1 C2';
            11         : Result := 'U1 R9';
            12         : Result := 'U1 OPEN + No-ERC (latch-off)';
            13         : Result := 'U1 OPEN + No-ERC (enabled)';
            14         : Result := 'U1 R4';
            15         : Result := 'U1 EFUSE_nFLT';
            16         : Result := 'U1 R6 / R7';
            17         : Result := 'U1 EFUSE_PGOOD';
            18, 19, 20 : Result := 'U1 VM_BUS';
        End;
    End;
End;

Procedure AuditPins01(C : ISch_Component; Drawing, Phase : WideString;
                      Expected, Seen, Rows : TStringList; Var Stage : WideString);
Var
    It : ISch_Iterator;
    P : ISch_Pin;
    Hot, Numbers : TStringList;
    X, Y, Step : TCoord;
    K : Integer;
    Ref, Part, Num, Key, XY, Identity : WideString;
Begin
    Ref := C.LibReference;
    Step := Grid01(1);
    Hot := TStringList.Create;
    Numbers := TStringList.Create;
    Try
        It := C.SchIterator_Create;
        Try
            It.AddFilter_ObjectSet(MkSet(ePin));
            P := It.FirstSchObject;
            While P <> Nil Do
            Begin
                Part := IntToStr(P.OwnerPartId);
                Num := P.Designator;
                Key := Part + Tab01 + Num;
                Stage := Phase + ' pin identity ' + Ref + ' part ' + Part + ' pin ' + Num;
                If (Num = '') Or (Numbers.IndexOf(Key) >= 0) Then Raise('Bad pin number');
                Numbers.Add(Key);
                Identity := Id01(Ref, P.OwnerPartId, Num, P.Name);
                K := Expected.IndexOf(Identity);
                If K < 0 Then Raise('Unexpected pin');
                If Expected.Strings[K] <> Identity Then Raise('Case mismatch');
                If P.IsHidden Or (P.OwnerPartDisplayMode <> 0) Then Raise('Invisible pin');
                If (P.OwnerPartId < 1) Or (P.OwnerPartId > C.PartCountNoPart0) Then
                    Raise('Wrong part number');
                Seen.Add(Identity);
                End01(P, X, Y);
                Stage := Phase + ' hot spot ' + Ref + ' part ' + Part + ' pin ' + Num;
                If (X Mod Step <> 0) Or (Y Mod Step <> 0) Then Raise('Off grid');
                XY := IntToStr(Round(CoordToMils(X))) + Tab01 + IntToStr(Round(CoordToMils(Y)));
                If Hot.IndexOf(Part + Tab01 + XY) >= 0 Then Raise('Coincident endpoints');
                Hot.Add(Part + Tab01 + XY);
                Rows.Add('PIN' + Tab01 + Identity + Tab01 + XY + Tab01 + 'ON_GRID'
                         + Tab01 + Drawing + Tab01 + PinNote01(Ref, Num));
                P := It.NextSchObject;
            End;
            If Numbers.Count = 0 Then Raise('Empty component');
        Finally
            C.SchIterator_Destroy(It);
        End;
    Finally
        Numbers.Free;
        Hot.Free;
    End;
End;

Procedure Audit01(Lib : ISch_Lib; Phase : WideString; Names, Expected, Redrawn,
                  Rows : TStringList; Var Stage : WideString);
Var
    Seen, Components : TStringList;
    It : ISch_Iterator;
    C : ISch_Component;
    Ref, Drawing : WideString;
    I : Integer;
Begin
    Stage := Phase + ' - check library and counts';
    Rows.Clear;
    Rows.Add('Kind' + Tab01 + 'LibReference' + Tab01 + 'PartID' + Tab01 + 'PinNumber'
           + Tab01 + 'PinName' + Tab01 + 'HotX_mil' + Tab01 + 'HotY_mil' + Tab01
           + 'Grid100' + Tab01 + 'Drawing' + Tab01 + 'WiringIntent');
    If Names.Count <> 1095 Then Raise('Wrong symbol count');
    If Expected.Count <> 3499 Then Raise('Wrong pin count');
    Components := TStringList.Create;
    Seen := TStringList.Create;
    Try
        Components.Sorted := True;
        Seen.Sorted := True;
        It := Lib.SchLibIterator_Create;
        Try
            It.AddFilter_ObjectSet(MkSet(eSchComponent));
            C := It.FirstSchObject;
            While C <> Nil Do
            Begin
                Ref := C.LibReference;
                Stage := Phase + ' symbol ' + Ref;
                If (Names.IndexOf(Ref) < 0) Or (Components.IndexOf(Ref) >= 0) Then
                    Raise('Unexpected or duplicate component');
                Components.Add(Ref);
                Drawing := 'SHIFT';
                If Names.IndexOf(Ref) < 10 Then Drawing := 'NEW';
                If Ref = Jack01 Then Drawing := 'ORIGINAL';
                If (Ref = 'SMBJ26A') Or (Ref = 'BSS138') Then Drawing := 'VARIANT';
                If Redrawn.IndexOf(Ref) >= 0 Then Drawing := 'REDRAW';
                AuditPins01(C, Drawing, Phase, Expected, Seen, Rows, Stage);
                C := It.NextSchObject;
            End;
        Finally
            Lib.SchIterator_Destroy(It);
        End;
        Stage := Phase + ' compare all components and pins';
        If Components.Count <> Names.Count Then Raise('Missing component');
        If Seen.Count <> Expected.Count Then Raise('Missing pin');
        For I := 0 To Expected.Count - 1 Do
            If Expected.Strings[I] <> Seen.Strings[I] Then
            Begin
                Stage := Phase + ' missing ' + Expected.Strings[I];
                Raise('Incomplete pin list');
            End;
    Finally
        Seen.Free;
        Components.Free;
    End;
End;

Function Blank01(Lib : ISch_Lib) : ISch_Component;
Var
    It, Pins : ISch_Iterator;
    C : ISch_Component;
Begin
    Result := Nil;
    It := Lib.SchLibIterator_Create;
    Try
        It.AddFilter_ObjectSet(MkSet(eSchComponent));
        C := It.FirstSchObject;
        If C = Nil Then Exit;
        If It.NextSchObject <> Nil Then Raise('New library is not empty');
        Pins := C.SchIterator_Create;
        Try
            Pins.AddFilter_ObjectSet(MkSet(ePin));
            If Pins.FirstSchObject <> Nil Then Raise('Unexpected template pins');
        Finally
            C.SchIterator_Destroy(Pins);
        End;
        Result := C;
    Finally
        Lib.SchIterator_Destroy(It);
    End;
End;

Procedure SaveRows01(Rows : TStringList; Path : WideString);
Var
    Check : TStringList;
    I : Integer;
Begin
    Check := TStringList.Create;
    Try
        Rows.SaveToFile(Path);
        Check.LoadFromFile(Path);
        If Rows.Count <> Check.Count Then Raise('Short report');
        For I := 0 To Rows.Count - 1 Do
            If Check.Strings[I] <> Rows.Strings[I] Then Raise('TSV read-back failed');
    Finally
        Check.Free;
    End;
End;

Procedure Status01(Rows : TStringList; Kind, Note : WideString);
Var
    I : Integer;
    S : WideString;
Begin
    S := Kind;
    For I := 1 To 9 Do S := S + Tab01;
    Rows.Add(S + Note);
End;

Procedure CreateSymbols;
Var
    Root, Target, Report, Stage, Summary : WideString;
    Doc : IServerDocument;
    Lib : ISch_Lib;
    Blank, First : ISch_Component;
    Need, Names, Expected, Redrawn, Rows, BeforeSave : TStringList;
    I : Integer;
Begin
    If Client = Nil Then Exit;
    Root := Root01(Project01);
    If Root = '' Then Exit;
    Target := Root + Library01;
    Report := Root + Report01;
    If (Not FileExists(Root + Scan01)) Or (Not DirectoryExists(Root + Source01)) Then
    Begin
        ShowMessage('Keep ' + Scan01 + ' and ' + Source01 + ' together in ' + Root);
        Exit;
    End;
    If FileExists(Target) Or (Client.GetDocumentByPath(Target) <> Nil) Then
    Begin
        ShowMessage('Existing library will not be overwritten. Close it and move it'
                    + ' to a backup folder before rebuilding.' + NL01 + Target);
        Exit;
    End;
    If FileExists(Report) Then
        If Not ConfirmNoYes('Replace the previous step 01 log?' + NL01 + Report) Then Exit;
    Need := TStringList.Create;
    Names := TStringList.Create;
    Expected := TStringList.Create;
    Redrawn := TStringList.Create;
    Rows := TStringList.Create;
    BeforeSave := TStringList.Create;
    Try
        Stage := 'Initialize';
        Try
            Need.Sorted := True;
            Need.Duplicates := dupIgnore;
            Expected.Sorted := True;
            Expected.Duplicates := dupError;
            ReadScan01(Root + Scan01, Need, Expected, Stage);
            Stage := 'Create new library ' + Target;
            Doc := Client.OpenNewDocument('SCHLIB', Library01, Library01, False);
            If Doc = Nil Then Raise('Cannot open new SchLib');
            Doc.SetFileName(Target);
            Client.ShowDocument(Doc);
            If Not SameText(Doc.FileName, Target) Then Raise('Wrong target filename');
            If SchServer = Nil Then Raise('No schematic server');
            Lib := SchServer.GetCurrentSchDocument;
            If Lib = Nil Then Raise('No destination document');
            If Lib.ObjectId <> eSchLib Then Raise('Not a SchLib');
            If (Not SameText(Lib.DocumentName, Target)) And
               (Not SameText(Lib.DocumentName, Library01)) Then Raise('Wrong active document');
            Stage := 'Inspect default component and set 100 mil grid';
            Blank := Blank01(Lib);
            SchServer.ProcessControl.PreProcess(Lib, '');
            Try
                Lib.SnapGridOn := True;
                Lib.SnapGridSize := Grid01(1);
                Lib.VisibleGridOn := True;
                Lib.VisibleGridSize := Grid01(1);
                Devices01(Lib, Names, Expected, First, Stage);
                Stage := 'Select U1 in new library';
                Lib.CurrentSchComponent := First;
                If Blank <> Nil Then Lib.RemoveSchComponent(Blank);
            Finally
                SchServer.ProcessControl.PostProcess(Lib, '');
            End;
            Basics01(Root + Source01, Doc, Lib, Need, Names, Redrawn, Stage);
            Client.ShowDocument(Doc);
            Lib.CurrentSchComponent := First;
            Lib.GraphicallyInvalidate;
            Audit01(Lib, 'Before save', Names, Expected, Redrawn, Rows, Stage);
            BeforeSave.Sorted := True;
            For I := 1 To Rows.Count - 1 Do BeforeSave.Add(Rows.Strings[I]);
            Stage := 'Save new library ' + Target;
            If FileExists(Target) Then Raise('Target already exists');
            If Not SameText(Doc.FileName, Target) Then Raise('Filename changed');
            Doc.Modified := True;
            If Not Doc.DoFileSave('SCHLIB') Then Raise('Save failed');
            If Not FileExists(Target) Then Raise('No SchLib on disk');
            Stage := 'Reopen saved library ' + Target;
            If Doc.Modified Then Raise('Unsaved changes');
            Client.CloseDocument(Doc);
            If Client.GetDocumentByPath(Target) <> Nil Then Raise('Still open');
            Doc := Client.OpenDocument('SCHLIB', Target);
            If Doc = Nil Then Raise('Cannot reload');
            Client.ShowDocument(Doc);
            Lib := SchServer.GetSchDocumentByPath(Target);
            If Lib = Nil Then Raise('Saved library missing');
            If Lib.ObjectId <> eSchLib Then Raise('Wrong saved file type');
            Audit01(Lib, 'After reload', Names, Expected, Redrawn, Rows, Stage);
            { Ignore iterator order. A complete row includes both hot coordinates. }
            Stage := 'Compare pin positions before save and after reload';
            For I := 1 To Rows.Count - 1 Do
                If BeforeSave.IndexOf(Rows.Strings[I]) < 0 Then
                Begin
                    Stage := 'Changed position after reload - ' + Rows.Strings[I];
                    Raise('Shifted pin');
                End;
            Summary := 'OK   Symbols=' + IntToStr(Names.Count) + '   Pins='
                     + IntToStr(Expected.Count) + '   OFF_GRID=0   Errors=0   Redrawn='
                     + IntToStr(Redrawn.Count) + '   Reopened=YES';
            Status01(Rows, 'SUMMARY', Summary);
            Stage := 'Save and verify ' + Report;
            SaveRows01(Rows, Report);
            ShowMessage('Step 01' + NL01 + Summary + NL01 + Target + NL01 + Report);
        Except
            Summary := 'Step 01 stopped' + NL01 + Stage;
            Try
                Rows.Clear;
                Rows.Add('Kind' + Tab01 + 'FailedStage');
                Rows.Add('ERROR' + Tab01 + Stage);
                Rows.SaveToFile(Report);
                Summary := Summary + NL01 + Report;
            Except
                Summary := Summary + NL01 + 'Could not write ' + Report;
            End;
            ShowMessage(Summary + NL01 + 'Do not use a partial library. Send this message.');
        End;
    Finally
        BeforeSave.Free;
        Rows.Free;
        Redrawn.Free;
        Expected.Free;
        Names.Free;
        Need.Free;
    End;
End;
