		ORG     $0
        DC.L    $8000
        DC.L    INICIO
        ORG     $400

MR1A    EQU     $effc01
MR2A    EQU     $effc01
SRA     EQU     $effc03
CSRA    EQU     $effc03
CRA     EQU     $effc05
TBA     EQU     $effc07
RBA     EQU     $effc07
MR1B    EQU     $effc11
MR2B    EQU     $effc11
SRB     EQU     $effc13
CSRB    EQU     $effc13
CRB     EQU     $effc15
TBB     EQU     $effc17
RBB     EQU     $effc17
ACR     EQU     $effc09
IMR     EQU     $effc0B
ISR     EQU     $effc0B
IVR     EQU     $effc19

INICIO: MOVE.L  #$8000,A7  *inicializo pila
        BSR     INIT	
        MOVE.W  #$2000,SR	*habilitar interrupciones globales
BuclePpa: 
        BRA     BuclePpa	*bucle infinito

INIT:   
        MOVE.B  #$10,CRA	*reseteo puntero modo A
        MOVE.B  #$03,MR1A	*A 8bits
        MOVE.B  #$00,MR2A	*modo normal
        MOVE.B  #$CC,CSRA	*velocidad 
        MOVE.B  #$05,CRA	*enciendo tx y rx de A
        
        MOVE.B  #$10,CRB	*reseteo puntero modo B
        MOVE.B  #$03,MR1B	*B 8bits
        MOVE.B  #$00,MR2B	*modo normal
        MOVE.B  #$CC,CSRB	*velocidad
        MOVE.B  #$05,CRB	*enciendo tz y rx de B

        MOVE.B  #$00,ACR	
        MOVE.B  #$40,IVR	
        MOVE.L  #RTI,$100	*direccion RTI->100
        MOVE.B  #%00100010,IMRcopia	*activar bits de rxA rxB en la copia
        MOVE.B  IMRcopia,IMR  	*lo vuelco a registro real   
        BSR     INI_BUFS
        RTS

SCAN:   LINK    A6,#0	*marco pila
        MOVE.L  8(A6),A0	*buffer destino
        EOR.L   D4,D4	* lo limpio
        MOVE.W  12(A6),D4	*descriptor (0 o 1)
        EOR.L   D3,D3	*lo limpio
        MOVE.W  14(A6),D3	*tamaño a leer
        EOR.L   D2,D2	*contador byte leido

        CMP.W   #0,D4	*A?
        BEQ     ScanStrt
        CMP.W   #1,D4	*B?
        BEQ     ScanStrt
        MOVE.L  #$FFFFFFFF,D0	*default -1
        BRA     ScanErr

ScanStrt:
        CMP.W   #0,D3	0 byte?
        BEQ     ScanFin

ScanLazo: 
        MOVE.L  D4,D0	*copio descriptor para lebreria
        MOVEM.L D2-D4/A0,-(A7)	*los salvo 
        BSR     LEECAR
        MOVEM.L (A7)+,D2-D4/A0	*los recupero
        CMP.L   #$FFFFFFFF,D0	*buffer vacio?
        BEQ     ScanFin
        MOVE.B  D0,(A0)+	*guardar la letra en memoria
        ADD.L   #1,D2	*leidos++
        SUB.W   #1,D3	*lo que me falta--
        BNE     ScanLazo	*si quedan, repito

ScanFin:  
        MOVE.L  D2,D0	*total leidos
ScanErr:
        UNLK    A6	*destruir marco de pila
        RTS

PRINT:  LINK    A6,#0	*marco de pila
        MOVE.L  8(A6),A1	*datos a enviar
        EOR.L   D4,D4	*limpio
        MOVE.W  12(A6),D4	*descriptor(0 o 1)
        EOR.L   D3,D3	*limpio
        MOVE.W  14(A6),D3	*tamaño a enviar
        EOR.L   D2,D2	*contador de bytes enviados

        CMP.W   #0,D4	*A?
        BEQ     PrntStrt
        CMP.W   #1,D4	*B?
        BEQ     PrntStrt
        MOVE.L  #$FFFFFFFF,D0	*default -1
        BRA     PrntErr

PrntStrt:
        CMP.W   #0,D3	*0 byte?
        BEQ     PrntFin

PrntLazo: 
        EOR.L   D1,D1	*lo limpio
        MOVE.B  (A1)+,D1	*cojo la letra de memoria
        MOVE.L  D4,D0	*cojo descriptor
        ADD.L   #2,D0	*para pasarlo a tx
        MOVEM.L D2-D4/A1,-(A7)	*los salvo
        BSR     ESCCAR
        MOVEM.L (A7)+,D2-D4/A1	*los recupero
        CMP.L   #$FFFFFFFF,D0	*llenado buffer?
        BEQ     PrntAct
        ADD.L   #1,D2	*enviados++
        SUB.W   #1,D3	*lo que me falta--
        BNE     PrntLazo

PrntAct:
        CMP.W   #0,D4	*A?
        BEQ     PrntOnA	
PrntOnB:
        BSET    #4,IMRcopia	*enciendo bit de transmision b
        BRA     PrntImr
PrntOnA:
        BSET    #0,IMRcopia	*enciendo bit de transmision a
PrntImr:
        MOVE.B  IMRcopia,IMR	*aplico cambios
        
PrntFin:
        MOVE.L  D2,D0	*total enviados
PrntErr:
        UNLK    A6	*destruyo marco pila
        RTS

RTI:    MOVEM.L D0-D7/A0-A6,-(A7)	*los salvo
RtiBucle:
        EOR.L   D1,D1	*llegado letra al puerto a?
        MOVE.B  ISR,D1	*leo que periferico interrumpe
        AND.B   IMRcopia,D1	*filtro solo los que tengo encendidos
		
        BTST    #1,D1	*llegado letra al puerto a?
        BNE     RtiRxA	*atender txa
        BTST    #5,D1	*llegado letra al puerto b?
        BNE     RtiRxB	*atender rxb
        BTST    #0,D1	*me pide mas datos?
        BNE     RtiTxA	*atender txa
        BTST    #4,D1	*me pide mas datos?
        BNE     RtiTxB	*atender rxb
        BRA     RtiFin	*si no queda nada

RtiRxA:  
        EOR.L   D1,D1	*lo limpio
        MOVE.B  RBA,D1	*captura la letra linea a          
        MOVE.L  #0,D0	*destino: descriptor 0
        BSR     ESCCAR	
        BRA     RtiBucle	*vuelve al bucle a ver si hay mas cosas

RtiRxB:  
        EOR.L   D1,D1	
        MOVE.B  RBB,D1  * captura la letra linea b        
        MOVE.L  #1,D0	*destino: descriptor 1
        BSR     ESCCAR
        BRA     RtiBucle

RtiTxA:   
        MOVE.L  #2,D0	*origen: descriptor 2
        BSR     LEECAR
        CMP.L   #$FFFFFFFF,D0	*buffer vacio?
        BEQ     TxOffA	
        MOVE.B  D0,TBA     *envia la letra a la pantalla a     	
        BRA     RtiBucle
TxOffA:  
        BCLR    #0,IMRcopia	*quito el bit de txb en la copia
        MOVE.B  IMRcopia,IMR	*aplico
        BRA     RtiBucle

RtiTxB:   
        MOVE.L  #3,D0	*origen: descriptor 3
        BSR     LEECAR
        CMP.L   #$FFFFFFFF,D0	*buffer vacio?
        BEQ     TxOffB
        MOVE.B  D0,TBB     	     *envia la letra a la pantalla b
        BRA     RtiBucle
TxOffB:  
        BCLR    #4,IMRcopia	*quito el bit de txb en la copia
        MOVE.B  IMRcopia,IMR	*aplico
        BRA     RtiBucle

RtiFin:
        MOVEM.L (A7)+,D0-D7/A0-A6	*los restauro
        RTE

*datos
        ORG     $2000
IMRcopia: DC.B  0	*datos
        DS.B    1
BUFFER: DS.B    2100

        INCLUDE bib_aux.s
		
		
		
		
		



INICIO: MOVE.L  #$8000,A7
        BSR     INIT
        MOVE.W  #$2000,SR
Bucle:  BRA     Bucle

BUCPR:  MOVE.W  #10, PARTAM
        MOVE.L  #BUFFER, PARDIR
OTRAL:  MOVE.W  PARTAM,-(A7)
        MOVE.W  #0,-(A7)
        MOVE.L  PARDIR,-(A7)
        BSR     SCAN
        ADD.L   #8,A7
        ADD.L   D0,PARDIR
        SUB.W   D0,PARTAM
        BNE     OTRAL
        
        MOVE.W  #10, PARTAM
        MOVE.L  #BUFFER, PARDIR
OTRAE:  MOVE.W  PARTAM,-(A7)
        MOVE.W  #1,-(A7)
        MOVE.L  PARDIR,-(A7)
        BSR     PRINT
        ADD.L   #8,A7
        ADD.L   D0,PARDIR
        SUB.W   D0,PARTAM
        BNE     OTRAE
        BRA     BUCPR