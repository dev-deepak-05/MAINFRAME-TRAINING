       IDENTIFICATION DIVISION.
       PROGRAM-ID. TELPGM49.
      *----------------------------------------------------------
      * CDR VALIDATION: SPLIT DEDUPED CDRS INTO CLEAN AND ERROR
      *----------------------------------------------------------
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT IN-FILE  ASSIGN TO INCDR
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-IN-ST.
           SELECT VAL-FILE ASSIGN TO OUTVAL
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-VAL-ST.
           SELECT ERR-FILE ASSIGN TO OUTERR
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-ERR-ST.
       DATA DIVISION.
       FILE SECTION.
       FD  IN-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 150 CHARACTERS.
           COPY CDRIN.
       FD  VAL-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 150 CHARACTERS.
       01  VAL-REC               PIC X(150).
       FD  ERR-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 120 CHARACTERS.
           COPY CDRERR.
       WORKING-STORAGE SECTION.
       01  WS-IN-ST              PIC XX     VALUE SPACES.
       01  WS-VAL-ST             PIC XX     VALUE SPACES.
       01  WS-ERR-ST             PIC XX     VALUE SPACES.
       01  WS-EOF                PIC X      VALUE 'N'.
           88  END-OF-FILE                  VALUE 'Y'.
       01  WS-ERR-CODE           PIC X(04)  VALUE SPACES.
       01  WS-ERR-TEXT           PIC X(30)  VALUE SPACES.
       01  WS-READ-CNT           PIC 9(05)  VALUE ZERO.
       01  WS-VOICE-CNT          PIC 9(05)  VALUE ZERO.
       01  WS-SMS-CNT            PIC 9(05)  VALUE ZERO.
       01  WS-DATA-CNT           PIC 9(05)  VALUE ZERO.
       01  WS-REJ-CNT            PIC 9(05)  VALUE ZERO.
       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-OPEN-FILES
           PERFORM 2000-PROCESS UNTIL END-OF-FILE
           PERFORM 3000-CLOSE-AND-REPORT
           STOP RUN.
       1000-OPEN-FILES.
           OPEN INPUT  IN-FILE
           OPEN OUTPUT VAL-FILE
           OPEN OUTPUT ERR-FILE
           IF WS-IN-ST NOT = '00' OR WS-VAL-ST NOT = '00'
              OR WS-ERR-ST NOT = '00'
              DISPLAY 'OPEN ERROR IN=' WS-IN-ST ' VAL=' WS-VAL-ST
                      ' ERR=' WS-ERR-ST
              MOVE 16 TO RETURN-CODE
              STOP RUN
           END-IF
           PERFORM 2100-READ-NEXT.
       2000-PROCESS.
           ADD 1 TO WS-READ-CNT
           PERFORM 2200-VALIDATE
           IF WS-ERR-CODE = SPACES
              PERFORM 2300-WRITE-VALID
           ELSE
              PERFORM 2400-WRITE-ERROR
           END-IF
           PERFORM 2100-READ-NEXT.
       2100-READ-NEXT.
           READ IN-FILE
              AT END SET END-OF-FILE TO TRUE
           END-READ
           IF WS-IN-ST NOT = '00' AND WS-IN-ST NOT = '10'
              DISPLAY 'READ ERROR, STATUS: ' WS-IN-ST
              MOVE 16 TO RETURN-CODE
              STOP RUN
           END-IF.
       2200-VALIDATE.
           MOVE SPACES TO WS-ERR-CODE
           MOVE SPACES TO WS-ERR-TEXT
           EVALUATE TRUE
              WHEN CDR-MSISDN IS NOT NUMERIC
                 MOVE 'E001' TO WS-ERR-CODE
                 MOVE 'INVALID MSISDN' TO WS-ERR-TEXT
              WHEN CDR-SERVICE NOT = 'VOICE'
               AND CDR-SERVICE NOT = 'SMS'
               AND CDR-SERVICE NOT = 'DATA'
                 MOVE 'E002' TO WS-ERR-CODE
                 MOVE 'INVALID SERVICE TYPE' TO WS-ERR-TEXT
              WHEN CDR-TOWER = SPACES
                 MOVE 'E003' TO WS-ERR-CODE
                 MOVE 'BLANK CELL TOWER ID' TO WS-ERR-TEXT
              WHEN CDR-END-TS < CDR-START-TS
                 MOVE 'E004' TO WS-ERR-CODE
                 MOVE 'END TIME BEFORE START TIME' TO WS-ERR-TEXT
              WHEN CDR-DURATION IS NOT NUMERIC
                 MOVE 'E005' TO WS-ERR-CODE
                 MOVE 'INVALID DURATION' TO WS-ERR-TEXT
              WHEN CDR-DURATION < 0
                 MOVE 'E005' TO WS-ERR-CODE
                 MOVE 'NEGATIVE DURATION' TO WS-ERR-TEXT
              WHEN OTHER
                 CONTINUE
           END-EVALUATE.
       2300-WRITE-VALID.
           MOVE CDR-REC TO VAL-REC
           WRITE VAL-REC
           IF WS-VAL-ST NOT = '00'
              DISPLAY 'WRITE ERROR (VALID), STATUS: ' WS-VAL-ST
              MOVE 16 TO RETURN-CODE
              STOP RUN
           END-IF
           EVALUATE CDR-SERVICE
              WHEN 'VOICE' ADD 1 TO WS-VOICE-CNT
              WHEN 'SMS'   ADD 1 TO WS-SMS-CNT
              WHEN 'DATA'  ADD 1 TO WS-DATA-CNT
           END-EVALUATE.
       2400-WRITE-ERROR.
           MOVE SPACES TO ERR-REC
           MOVE WS-ERR-CODE TO ERR-CODE
           MOVE WS-ERR-TEXT TO ERR-REASON
           MOVE CDR-ID TO ERR-CDR-ID
           MOVE CDR-MSISDN TO ERR-MSISDN
           WRITE ERR-REC
           IF WS-ERR-ST NOT = '00'
              DISPLAY 'WRITE ERROR (ERROR FILE), STATUS: ' WS-ERR-ST
              MOVE 16 TO RETURN-CODE
              STOP RUN
           END-IF
           ADD 1 TO WS-REJ-CNT.
       3000-CLOSE-AND-REPORT.
           CLOSE IN-FILE
           CLOSE VAL-FILE
           CLOSE ERR-FILE
           DISPLAY 'RECORDS READ : ' WS-READ-CNT
           DISPLAY 'VOICE CDRS   : ' WS-VOICE-CNT
           DISPLAY 'SMS CDRS     : ' WS-SMS-CNT
           DISPLAY 'DATA CDRS    : ' WS-DATA-CNT
           DISPLAY 'REJECTED     : ' WS-REJ-CNT.
