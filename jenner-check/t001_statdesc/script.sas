/* jenner-check bundle: exercises %statdesc from
   "Macro Statistiques Descriptives.sas" (AMROUSSIAInes/Macro-Statistique-descriptive)

   The macro itself is copied unmodified below. What follows it is a small
   caller with mock patient data, added here because the macro has no caller
   in the source repo. It exercises all three branches of the macro:
     - quali=1, bin=0 : categorical variable  (proc freq, all levels)
     - quali=1, bin=1 : binary 0/1 variable    (proc freq, level "1" only)
     - quali=0        : continuous variable    (proc means n/mean/std/median/q1/q3/min/max)
*/

data statdesc ; format Variables $2000. label $2000. Items $1000. Valeurs $50. Bornes $30. Miss $30. ; run ;
%put 'SYNTAXE : %statdesc(table, variable, quali,bin , n , condition)' ;
%macro statdesc(table, variable, label, quali,bin ,  n ,condition) ;

	data table ; set &table. ; where &condition. ; run ;
	%put CALCUL DES EFFECTIFS DANS UN SOUS ECHANTILLON AVEC LA CONDITION : &condition. ;

%if &quali=1 %then %do ;

%if &bin.=0 %then %do;
		proc freq data=table noprint ;
			table &variable. / out=freq ;
			where &condition. ;
		run ;
		data missfreq (keep=missing);
			set freq;
			if _N_=1;
			if PERCENT=. then missing=COUNT;
			else missing=0;
		run;
		data freq ; set freq ;
			if PERCENT=. then delete;
		run ;
		data freq;
			merge freq missfreq;
			pourc=round((missing*100/&n.),.1);
			Miss=missing!!" ("!!compress(pourc) !!")";
			Variables="&variable." ;
			Items=put(&variable.,$30.) ;
			Valeurs=count!!" ("!!compress(round(percent,.1))!!")" ;
			if _N_=1 then label="&label";
			keep Variables Items Valeurs label Miss;
		run;
	%end;
	%else %if &bin.=1 %then %do;
		proc freq data=table noprint ;
			table &variable. / out=freq ;
			where &condition. ;
		run ;
		data missfreq (keep=missing);
			set freq;
			if _N_=1;
			if PERCENT=. then missing=COUNT
			else missing=0;
		run;
		data freq ; set freq ;
			if &variable.=1;
		run ;
		data freq;
			merge freq missfreq;
			pourc=round((missing*100/&n.),.1);
			Miss=missing!!" ("!!compress(pourc) !!")";
			Variables="&variable." ;
			Items=put(&variable.,$30.) ;
			Valeurs=count!!" ("!!compress(round(percent,.1))!!")" ;
			if _N_=1 then label="&label";
			keep Variables Valeurs label Miss;
		run;
	%end;
	data statdesc ; set statdesc freq ; run ;
%end ;
%else %do ;
	proc means data=&table. n nmiss mean std median q1 q3 min max maxdec=2 noprint nonobs ;
		var &variable. ;
		where &condition. ;
	output out=mean
		n(&variable.)=		effectif
		nmiss(&variable.)=	missing
		mean(&variable.)=	moyenne
		std(&variable.)=	ecarttype
		median(&variable.)=	mediane
		q1(&variable.)=		q1
		q3(&variable.)=		q3
		min(&variable.)=	min
		max(&variable.)=	max ;
	run ;
	data mean ; set mean ; n=effectif+missing; pourc=round((missing*100/n),.1);
		Variables="&variable." ;
		Miss=missing!!" ("!!compress(pourc) !!")";
		Valeurs=round(mediane,.1)!!" ["!!compress(round(q1,.1))!!" ; "!!compress(round(q3,.1))!!"]" ;
		Bornes="["!!compress(round(min, 0.1))!!" ; "!!compress(round(max, 0.1))!!"]" ;
		keep Variables Miss Valeurs Bornes label ;
		label Variables="Variables"  Valeurs="Valeurs" Bornes="[Min ; Max]" ;
		if _N_=1 then label="&label";
	run ;
	data statdesc ; set statdesc mean ; if Miss in ("           . (.)", "           0 (0)") then Miss=""; run ;
%end ;

proc datasets lib=work nolist ; delete  table mean freq missfreq; run ; quit ;

%mend ;

/* ---- caller added for this jenner-check bundle: mock patient cohort ---- */

data patients;
	length sexe $1 groupe $10;
	input id sexe $ groupe $ age age_diag;
	datalines;
1 F traite   45 41
2 M traite   62 58
3 F traite   58 55
4 M controle 71 69
5 F controle 39 .
6 M traite   50 48
7 F controle 66 63
8 M traite   57 54
9 F traite   .  60
10 M controle 44 42
11 F traite   61 59
12 M controle 49 47
13 F traite   53 50
14 M traite   68 65
15 F controle 36 34
16 M traite   72 70
17 F traite   59 57
18 M controle 41 39
19 F traite   64 62
20 M traite   55 53
;
run;

/* categorical: groupe (traite/controle), quali=1 bin=0 */
%statdesc(patients, groupe, Groupe de traitement, 1, 0, 20, 1=1);

/* binary: sexe recoded to 0/1 (1=female), quali=1 bin=1 */
data patients; set patients; sexe_f = (sexe='F'); run;
%statdesc(patients, sexe_f, Sexe feminin, 1, 1, 20, 1=1);

/* continuous: age, quali=0 */
%statdesc(patients, age, Age (ans), 0, 0, 20, 1=1);

proc print data=statdesc noobs label;
run;
