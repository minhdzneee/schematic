{ Group 12 - EE4401E - Gimbal v4 - Step 00, read only.

  Open Scripts\Gimbal_Schematic_Automation.PrjScr in Altium Designer.
  File > Run Script > 00_InspectSchLib.pas > InspectSchLib.
  If prompted, select that same PrjScr. Keep Scripts and Libraries
  together under the workspace folder. No installed libraries needed.
  Output: 00_LibReport.tsv in the workspace root. Import as tab-separated
  text, preserving pin names and numbers as text. Send the original file
  and a screenshot of the summary or the error dialog to the designer.

  PIN rows count actual pin objects across all parts, including hidden pins.
  X/Y = ISch_Pin.Location. HotX/HotY = electrical end in library coordinates.
  DX/DY = signed distance from the nearest 100 mil grid point in each axis.
  BBox = BoundingRectangle_Full (includes children). All distances in mil.
  NO_PINS keeps graphical symbols. ERROR rows mean the scan is incomplete.
  The last SUMMARY row is the completion marker. This is not an ERC check.
  With the supplied checkout, compare against 19 files, 1886 symbols and
  12399 pin records. For a visual spot check, compare both rows of
  Resistor.SchLib / RES 1210 with the two electrical ends in the editor.
  OFF_GRID is a measurement for step 01, not a failure to read the file.
}

Const
    ProjectFile00 = 'Gimbal_Schematic_Automation.PrjScr';
    SourceDir00   = 'Libraries\Altium-Libraly\';
    ReportFile00  = '00_LibReport.tsv';
    Tab00         = #9;
    NL00          = #13#10;

Function Tabs00(N : Integer) : String;
Var
    K : Integer;
Begin
    Result := '';
    For K := 1 To N Do Result := Result + Tab00;
End;

Function Cell00(S : WideString) : WideString;
Var
    I : Integer;
Begin
    If (Pos(#9, S) = 0) And (Pos(#10, S) = 0) And (Pos(#13, S) = 0) Then
    Begin
        Result := S;
        Exit;
    End;
    Result := '';
    For I := 1 To Length(S) Do
    Begin
        If (S[I] = #9) Or (S[I] = #10) Or (S[I] = #13) Then
            Result := Result + ' '
        Else
            Result := Result + S[I];
    End;
End;

Function Mil00(C : TCoord) : String;
Var
    S : String;
    P : Integer;
Begin
    S := FloatToStr(CoordToMils(C));
    P := Pos(',', S);
    If P > 0 Then S := Copy(S, 1, P - 1) + '.' + Copy(S, P + 1, Length(S));
    Result := S;
End;

Function Version00(AClient : IClient) : String;
Var
    Rec : IServerRecord;
Begin
    Result := '';
    Try
        Rec := AClient.GetServerRecordByName('CLIENT');
        If Rec <> Nil Then Result := Rec.GetVersion;
    Except
        Result := '';
    End;
    If Result = '' Then Result := 'Unknown - check Help > About';
End;

Function WorkspaceRoot00(ProjectName : String) : WideString;
Var
    WS : IWorkspace;
    Prj : IProject;
    Pick : TOpenDialog;
    I, Matches : Integer;
    Candidate, Chosen : WideString;
Begin
    Result := '';
    Matches := 0;
    Chosen := '';
    { The focused project can be unrelated. Only match our script project. }
    Try
        WS := GetWorkspace;
        If WS <> Nil Then
            For I := 0 To WS.DM_ProjectCount - 1 Do
            Begin
                Prj := WS.DM_Projects(I);
                If Prj <> Nil Then
                Begin
                    Candidate := Prj.DM_ProjectFullPath;
                    If SameText(ExtractFileName(Candidate), ProjectName) Then
                    Begin
                        Chosen := Candidate;
                        Matches := Matches + 1;
                    End;
                End;
            End;
    Except
        Matches := 0;
    End;
    { Run Script can load a project outside the workspace project list. }
    If (Matches <> 1) Or (Not FileExists(Chosen)) Then
    Begin
        Pick := TOpenDialog.Create(Nil);
        Try
            Pick.Title := 'Step 00 - Select Scripts\' + ProjectName;
            Pick.Filter := 'Gimbal script project|' + ProjectName;
            Pick.FileName := ProjectName;
            If Not Pick.Execute Then Exit;
            Chosen := Pick.FileName;
        Finally
            Pick.Free;
        End;
    End;
    If (Not SameText(ExtractFileName(Chosen), ProjectName)) Or
       (Not FileExists(Chosen)) Then
    Begin
        ShowMessage('Select the existing ' + ProjectName);
        Exit;
    End;
    Candidate := ExtractFilePath(Chosen);
    Result := ExtractFilePath(Copy(Candidate, 1, Length(Candidate) - 1));
End;

Function CheckIO00(Root : WideString) : Boolean;
Var
    TestFile : WideString;
    Probe : TStringList;
    K : Integer;
Begin
    Result := False;
    K := 0;
    Repeat
        K := K + 1;
        TestFile := Root + '00_LibReport.check' + IntToStr(K) + '.tmp';
    Until Not FileExists(TestFile);
    Probe := TStringList.Create;
    Try
        Try
            Probe.Add('Gimbal00' + Tab00 + '100');
            Probe.SaveToFile(TestFile);
            Probe.Clear;
            Probe.LoadFromFile(TestFile);
            If Probe.Count = 1 Then
                Result := Probe.Strings[0] = 'Gimbal00' + Tab00 + '100';
        Finally
            Probe.Free;
            If FileExists(TestFile) Then DeleteFile(TestFile);
        End;
    Except
        Result := False;
    End;
End;

Procedure Status00(Rows : TStringList; Kind, LibFile, Ref, Note : WideString);
Begin
    { First three columns and column 23 only. }
    Rows.Add(Kind + Tab00 + Cell00(LibFile) + Tab00 + Cell00(Ref)
             + Tabs00(20) + Cell00(Note));
End;

Function PinFields00(Pin : ISch_Pin; Step : TCoord; Var OffCount : Integer) : WideString;
Var
    X, Y, HotX, HotY, L, DX, DY : TCoord;
    Angle, Grid, Hidden : String;
Begin
    X := Pin.Location.X;
    Y := Pin.Location.Y;
    L := Pin.PinLength;
    HotX := X;
    HotY := Y;
    Angle := '';
    Case Pin.Orientation Of
        eRotate0   : Begin Angle := '0';   HotX := X + L; End;
        eRotate90  : Begin Angle := '90';  HotY := Y + L; End;
        eRotate180 : Begin Angle := '180'; HotX := X - L; End;
        eRotate270 : Begin Angle := '270'; HotY := Y - L; End;
    End;
    If Angle = '' Then Raise('Unexpected pin orientation');
    { Test the actual electrical end BEFORE conversion to a display string. }
    DX := HotX - Round(HotX / Step) * Step;
    DY := HotY - Round(HotY / Step) * Step;
    Grid := 'ON_GRID';
    If (DX <> 0) Or (DY <> 0) Then
    Begin
        Grid := 'OFF_GRID';
        OffCount := OffCount + 1;
    End;
    Hidden := '0';
    If Pin.IsHidden Then Hidden := '1';
    Result := Cell00(Pin.Designator) + Tab00 + Cell00(Pin.Name) + Tab00
            + IntToStr(Pin.OwnerPartId) + Tab00 + IntToStr(Pin.OwnerPartDisplayMode)
            + Tab00 + Hidden + Tab00 + Mil00(X) + Tab00 + Mil00(Y) + Tab00
            + Mil00(L) + Tab00 + Angle + Tab00 + Mil00(HotX) + Tab00 + Mil00(HotY)
            + Tab00 + Grid + Tab00 + Mil00(DX) + Tab00 + Mil00(DY);
End;

Procedure Symbol00(Comp : ISch_Component; LibFile, Ref : WideString; Rows : TStringList;
                   Step : TCoord; Var PinTotal, OffTotal : Integer; Var Stage : WideString);
Var
    R : TCoordRect;
    Pins : TStringList;
    It : ISch_Iterator;
    P : ISch_Pin;
    Box, Prefix : WideString;
    K, OffCount : Integer;
Begin
    Stage := 'Read BoundingRectangle_Full';
    R := Comp.BoundingRectangle_Full;
    Box := Mil00(R.Left) + Tab00 + Mil00(R.Bottom) + Tab00
         + Mil00(R.Right) + Tab00 + Mil00(R.Top);
    OffCount := 0;
    Pins := TStringList.Create;
    Try
        Stage := 'Create pin iterator';
        It := Comp.SchIterator_Create;
        If It = Nil Then Raise('Cannot create pin iterator');
        Try
            It.AddFilter_ObjectSet(MkSet(ePin));
            P := It.FirstSchObject;
            While P <> Nil Do
            Begin
                Stage := 'Read pin object ' + IntToStr(Pins.Count + 1);
                Pins.Add(PinFields00(P, Step, OffCount));
                P := It.NextSchObject;
            End;
        Finally
            Comp.SchIterator_Destroy(It);
        End;
        Stage := 'Write symbol rows';
        Prefix := Tab00 + Cell00(LibFile) + Tab00 + Cell00(Ref)
                + Tab00 + IntToStr(Pins.Count);
        If Pins.Count = 0 Then
            Rows.Add('NO_PINS' + Prefix + Tabs00(15) + Box + Tab00)
        Else
            For K := 0 To Pins.Count - 1 Do
                Rows.Add('PIN' + Prefix + Tab00 + Pins.Strings[K] + Tab00 + Box + Tab00);
        PinTotal := PinTotal + Pins.Count;
        OffTotal := OffTotal + OffCount;
    Finally
        Pins.Free;
    End;
End;

Procedure Library00(FullPath, LibFile : WideString; Rows : TStringList; Step : TCoord;
                    Var SymTotal, PinTotal, OffTotal, Errors : Integer);
Var
    Doc : IServerDocument;
    Lib : ISch_Lib;
    It : ISch_Iterator;
    Comp : ISch_Component;
    Ref, Stage : WideString;
    OpenedHere : Boolean;
Begin
    Stage := 'Open SCHLIB';
    Ref := '';
    Try
        Doc := Client.GetDocumentByPath(FullPath);
        OpenedHere := Doc = Nil;
        If OpenedHere Then Doc := Client.OpenDocument('SCHLIB', FullPath);
        If Doc = Nil Then Raise('Open failed');
        Try
            Stage := 'Resolve schematic library by path';
            If OpenedHere Then Client.ShowDocument(Doc);
            If SchServer = Nil Then Raise('Schematic server unavailable');
            Lib := SchServer.GetSchDocumentByPath(FullPath);
            If Lib = Nil Then
            Begin
                Client.ShowDocument(Doc);
                Lib := SchServer.GetSchDocumentByPath(FullPath);
            End;
            If Lib = Nil Then Raise('Document unavailable');
            If Lib.ObjectId <> eSchLib Then Raise('Wrong document type');
            Stage := 'Create SchLib iterator';
            It := Lib.SchLibIterator_Create;
            If It = Nil Then Raise('Cannot create SchLib iterator');
            Try
                It.AddFilter_ObjectSet(MkSet(eSchComponent));
                Stage := 'No library components returned';
                Comp := It.FirstSchObject;
                If Comp = Nil Then Raise('Empty library');
                While Comp <> Nil Do
                Begin
                    Ref := '';
                    Try
                        Stage := 'Read LibReference';
                        Ref := Comp.LibReference;
                        Symbol00(Comp, LibFile, Ref, Rows, Step, PinTotal, OffTotal, Stage);
                        SymTotal := SymTotal + 1;
                    Except
                        Errors := Errors + 1;
                        Status00(Rows, 'ERROR', LibFile, Ref, Stage);
                    End;
                    Stage := 'Advance SchLib iterator';
                    Comp := It.NextSchObject;
                End;
            Finally
                Lib.SchIterator_Destroy(It);
            End;
            Ref := '';
            Stage := 'Close inspected library';
        Finally
            { Borrowed editor documents are never closed. Never save a library. }
            If OpenedHere Then Client.CloseDocument(Doc);
        End;
    Except
        Errors := Errors + 1;
        Status00(Rows, 'ERROR', LibFile, Ref, Stage);
    End;
End;

Procedure InspectSchLib;
Var
    Root, Source, Target, FullPath, RelPath, Version, State, Summary : WideString;
    Files, Rows, Check : TStringList;
    Step : TCoord;
    I, SymTotal, PinTotal, OffTotal, Errors : Integer;
Begin
    If Client = Nil Then Exit;
    Root := WorkspaceRoot00(ProjectFile00);
    If Root = '' Then Exit;
    Source := Root + SourceDir00;
    Target := Root + ReportFile00;
    If Not DirectoryExists(Source) Then
    Begin
        ShowMessage('Missing library folder' + NL00 + Source);
        Exit;
    End;
    If Not CheckIO00(Root) Then
    Begin
        ShowMessage('Cannot write and read back a test file in' + NL00 + Root
                    + NL00 + 'Use a writable ASCII path such as C:\Altium_Gimbal_v4\');
        Exit;
    End;
    Files := TStringList.Create;
    Rows := TStringList.Create;
    Check := TStringList.Create;
    Try
        Files.Sorted := True;
        Files.Duplicates := dupIgnore;
        FindFiles(Source, '*.SchLib', faAnyFile, True, Files);
        If Files.Count = 0 Then
        Begin
            ShowMessage('No .SchLib files in' + NL00 + Source);
            Exit;
        End;
        If FileExists(Target) Then
            If Not ConfirmNoYes('Replace existing report?' + NL00 + Target) Then Exit;
        Version := Version00(Client);
        Step := MilsToCoord(100);
        SymTotal := 0;
        PinTotal := 0;
        OffTotal := 0;
        Errors := 0;
        Rows.Add('Kind' + Tab00 + 'SchLib' + Tab00 + 'LibReference' + Tab00
               + 'PinCount' + Tab00 + 'PinNumber' + Tab00 + 'PinName' + Tab00
               + 'PartID' + Tab00 + 'DisplayMode' + Tab00 + 'Hidden' + Tab00
               + 'X_mil' + Tab00 + 'Y_mil' + Tab00 + 'PinLength_mil' + Tab00
               + 'Orientation_deg' + Tab00 + 'HotX_mil' + Tab00 + 'HotY_mil' + Tab00
               + 'Grid100' + Tab00 + 'DX_mil' + Tab00 + 'DY_mil' + Tab00
               + 'BBoxLeft_mil' + Tab00 + 'BBoxBottom_mil' + Tab00 + 'BBoxRight_mil'
               + Tab00 + 'BBoxTop_mil' + Tab00 + 'Note');
        For I := 0 To Files.Count - 1 Do
        Begin
            FullPath := Files.Strings[I];
            If SameText(Copy(FullPath, 1, Length(Source)), Source) Then
                RelPath := Copy(FullPath, Length(Source) + 1, Length(FullPath))
            Else
            Begin
                RelPath := FullPath;
                If (Pos(':', FullPath) = 0) And (Copy(FullPath, 1, 2) <> '\\') Then
                    FullPath := Source + RelPath;
            End;
            Library00(FullPath, RelPath, Rows, Step, SymTotal, PinTotal, OffTotal, Errors);
        End;
        State := 'OK';
        { Independent counts from source headers and pin records at 6aab58f.
          They only flag discrepancies. They do not limit the scan. }
        If (Files.Count <> 19) Or (SymTotal <> 1886) Or (PinTotal <> 12399) Then
            State := 'CHECK_COUNTS';
        If Errors > 0 Then State := 'PARTIAL';
        Summary := State + '   Files=' + IntToStr(Files.Count)
                 + '   Symbols=' + IntToStr(SymTotal) + '   Pins=' + IntToStr(PinTotal)
                 + '   OFF_GRID=' + IntToStr(OffTotal) + '   Errors=' + IntToStr(Errors)
                 + '   Altium=' + Version;
        Status00(Rows, 'SUMMARY', '', '', Summary);
        Try
            Rows.SaveToFile(Target);
            Check.LoadFromFile(Target);
            If Check.Count <> Rows.Count Then Raise('Incomplete output');
            For I := 0 To Rows.Count - 1 Do
                If Check.Strings[I] <> Rows.Strings[I] Then Raise('Read-back mismatch');
        Except
            ShowMessage('Cannot save or verify the complete TSV. Close it if open,'
                        + ' then check permissions and encoding.' + NL00 + Target);
            Exit;
        End;
        ShowMessage('Step 00' + NL00 + Summary + NL00 + Target);
    Finally
        Check.Free;
        Rows.Free;
        Files.Free;
    End;
End;
