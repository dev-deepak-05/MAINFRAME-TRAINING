       01  CDR-REC.
           05  CDR-ID            PIC X(12).
           05  CDR-MSISDN        PIC X(10).
           05  CDR-SERVICE       PIC X(05).
           05  CDR-TOWER         PIC X(08).
           05  CDR-START-TS      PIC X(14).
           05  CDR-END-TS        PIC X(14).
           05  CDR-DURATION      PIC S9(07)
                                 SIGN IS LEADING SEPARATE CHARACTER.
           05  CDR-CALLED-NO     PIC X(10).
           05  FILLER            PIC X(69).
