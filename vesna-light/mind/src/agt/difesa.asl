{ include( "vesna.asl" ) }
{ include( "negoziazione/dnm_patteggiamento.asl" ) }
{ include( "negoziazione/gnp_partecipante.asl" ) }

// ============================================================
//  ATTO 3 - IL TRIBUNALE: la Difesa (la parte del giocatore).
//
//  Ruolo di AUCTION PARTICIPANT (AP) secondo Muscar et al. 2012, stessa
//  equazione del procuratore:
//
//      AP = GNP_participant + DNM_participant + CNS
//
//  Sulla scala 0..10 degli esiti la difesa vuole valori BASSI: funzione di
//  punteggio secondo Faratin et al. 1998 V_d(x) = 1 - x/10, decrescente.
//
//  Parte da 0 (assoluzione piena) e sale verso il proprio valore di riserva
//  ris_d, che è il massimo che accetterebbe:
//
//      x_d(t) = 0 + alfa_d(t) * ris_d
//
//  Nota: la difesa NON è il giocatore. Il giocatore ha già giocato la sua
//  partita nella fase 1 (l'udienza), presentando prove e rispondendo alle
//  domande; qui la difesa negozia per lui usando quello che le ha lasciato in
//  mano. È anche l'agente che spende gli ARGOMENTI: secondo Rahwan et al.
//  ogni proposta può portare con se' la citazione di una prova, e un
//  argomento forte sposta il valore di riserva dell'avversario DURANTE la
//  trattativa. Le prove utilizzabili sono solo quelle davvero raccolte, e
//  ognuna è spendibile una volta sola.
//
//  L'elenco delle prove arriva dall'inventario tramite il canale già esistente
//  prova_raccolta(<id>, ottenuta): va aperto anche a questo agente.
// ============================================================

+!start
    :   .my_name( Me )
    <-  +ntpp( Me, tribunale );
        +at( Me, tribunale );
        +riserva( 5 );              // oltre la metà della scala non ha senso trattare
        +beta( 1.0 );               // lineare finchè la fase 1 non dice altro
        +kappa( 0.0 );              // prima offerta = assoluzione piena
        +verso( sale );             // direzione in cui concede
        +t_max( 8 );                // durata della trattativa, come il giudice
        +peso_depositato( 0 );      // si riempie al deposito in udienza
        !registrati;                // il "register" del GNP: mi costituisco
        .print("Sono la Difesa. Pronta a trattare per Bob.").

// Ogni prova raccolta in città diventa una munizione argomentativa per la
// trattativa (Rahwan). Qui la registro soltanto: sarà la CNS a decidere
// quando spenderla.
+prova_raccolta(Id, _) : not prova_in_mano(Id)
    <-  +prova_in_mano(Id).

+prova_raccolta(_, _)
    <-  true.

// ---- Il deposito in udienza è ciò che le rende spendibili -----------
//  Una prova raccolta in città è solo "in mano"; diventa un argomento
//  utilizzabile nella trattativa (Rahwan) SOLO se il giocatore la deposita
//  formalmente davanti al giudice. Se salta quel passaggio, la difesa arriva 
//  alla trattativa disarmata: è l'atto del depositare a dare senso all'udienza, 
//  invece di renderla una formalità.
+prove_depositate
    <-  !deposita_tutte.

+!deposita_tutte
    :   prova_in_mano( P ) & peso_argomento( P, W ) & peso_depositato( T )
    <-  -prova_in_mano( P );
        +argomento_disponibile( P );
        T1 = T + W;
        -+peso_depositato( T1 );
        !deposita_tutte.

//  Finito il deposito, la difesa rivede QUANTO È DISPOSTA AD ACCETTARE.
//  Con prove pesanti in mano non ha motivo di accontentarsi di un
//  patteggiamento alto: se l'accusa non scende abbastanza, tanto vale
//  affrontare il dibattimento.

//  Serve anche a correggere un difetto misurato in taratura: la riserva
//  dell'accusa tocca presto il fondo scala, e da lì in poi le prove in più
//  non spostavano più nulla. Tutti i profili di giocatore bravo finivano
//  sullo stesso identico esito. Legando anche la riserva della difesa al peso
//  delle prove, il materiale raccolto continua a contare.
+!deposita_tutte
    :   peso_depositato( T ) & riserva( R )
    <-  Sconto = math.floor( T / 3 );
        NuovaR = math.max( 0, R - Sconto );
        -+riserva( NuovaR );
        .count( argomento_disponibile( _ ), N );
        .print("[DIFESA] depositate ", N, " prove (peso ", T,
               "): non accetto oltre ", NuovaR).

// ---- Effetto dell'udienza sulla propria strategia (CNS) ---------------
//  Un'udienza andata bene rende la difesa più sicura di sè: tiene la
//  posizione più a lungo invece di correre verso il proprio valore di
//  riserva. In termini di Faratin, beta scende verso il comportamento
//  BOULWARE (beta < 1: si concede solo verso la fine).

//  Serve anche a correggere un difetto visto al banco: con l'accusa ormai
//  alle corde, una difesa lineare svendeva comunque, chiudendo molto sopra
//  il minimo che avrebbe potuto ottenere.
+udienza_conclusa( C )
    <-  NuovoB = 1.0 - 0.25 * C;
        -+beta( NuovoB );
        .print("[DIFESA] dopo l'udienza il mio beta e' ", NuovoB).

//  In aula parla solo l'arbitro: procuratore e difesa non narrano nulla, si limitano a proporre
//  Questa resta quindi una stampa di servizio per il registro di Jason, utile a seguire la trattativa
//  dalla console senza doverla leggere a schermo.
+!narra( T )
    <-  .print("[LA DIFESA] ", T).
