/* mock stand-in for the xlsx import: month day year diagdt trt gender race */
data DEMOG;
	input month day year diagdt trt gender race;
	datalines;
5 4 1955 22238 0 2 4
2 3 1949 21520 1 2 5
5 26 1998 22283 0 1 2
9 12 1973 21783 1 1 1
4 1 1956 22348 0 2 3
3 10 1952 21796 1 2 1
10 11 1994 22187 0 2 5
3 8 1955 21984 1 2 1
9 27 2000 21807 0 1 3
12 10 1976 22368 1 1 4
10 10 1967 21941 0 2 2
5 9 1954 22332 1 1 1
8 21 1942 21787 0 2 3
11 7 1949 21568 1 2 2
11 15 1980 21782 0 1 3
12 19 1967 21828 1 1 3
1 23 1946 21734 0 2 5
4 4 1979 21839 1 1 3
1 2 1969 21865 0 1 3
11 11 1987 21518 1 2 3
3 25 1960 22167 0 2 5
2 10 1983 22132 1 1 4
3 9 1958 21890 0 1 3
1 12 1976 21545 1 2 2
6 10 1963 22085 0 1 4
4 14 2002 22438 1 1 1
1 2 1943 22254 0 1 5
3 20 1983 21541 1 2 5
6 2 1955 21625 0 2 4
4 16 1981 21706 1 1 4
8 2 1966 21724 0 2 4
11 14 1955 22350 1 1 4
1 2 1952 21760 0 2 2
4 25 1973 21737 1 2 3
6 2 1949 22412 0 2 5
10 13 1947 22485 1 1 4
2 14 1964 21715 0 1 3
11 16 1958 22318 1 2 4
4 21 1973 22320 0 2 3
7 16 1999 21576 1 2 2
;
run;

/*Summary stats for age*/
data DEMOG1;
	set DEMOG;
	format dob1 date9.;

	/*creating a new variable for date of birth*/
	dob=compress(cat(month, '/', day, '/', year));
	dob1=input(dob, mmddyy10.);

	/*calculating the age of patients*/
	age=(diagdt-dob1)/365;
	output;
	trt=2;
	output;
run;

/*Evaluating the statistical parameters for age (continuous)*/
proc sort data=demog1;
	by trt;
run;

proc means DATA=DEMOG1 noprint;
	VAR age;
	output out=agestat;
	by trt;
run;

data agestat;
	length value $10. _stat_ $50.;
	set agestat;
	ord=1;

	if _stat_='N' then
		do;
			subord=1;
			value=strip(put(age, 8.));
		end;
	else if _stat_='MEAN' then
		do;
			subord=2;
			value=strip(put(age, 8.1));
			_stat_='Mean';
		end;
	else if _stat_='STD' then
		do;
			subord=3;
			value=strip(put(age, 8.2));
			_stat_='Standard Deviation';
		end;
	else if _stat_='MIN' then
		do;
			subord=4;
			value=strip(put(age, 8.1));
			_stat_='Minimum';
		end;
	else if _stat_='MAX' then
		do;
			subord=5;
			value=strip(put(age, 8.1));
			_stat_='Maximum';
		end;
	rename _stat_=stat;
	drop _type_ _freq_ age;
run;

/*Evaluating the  statistical parameters for age group  */
proc format;
	value agegrp low-18='<=18 years' 18-65='18-65 years' 65-high='>65 years';

data demog4;
	set demog1;
	agegroup=put(age, agegrp.);
run;

proc freq data=demog4 noprint;
	table trt*agegroup/ outpct out=agegroup;
run;

data agegroup;
	set agegroup;
	value=cat(count, ' (', strip(put(round(PCT_ROW, .1) , 8.1)), '%)');
	ord=2;

	if agegroup='<=18 years' then
		subord=1;
	else if agegroup='18-65 years' then
		subord=2;
	else if agegroup='>65 years' then
		subord=3;
	rename agegroup=stat;
	drop count percent pct_col pct_row;
run;

/*Create derive dataset gender*/
proc format;
	value genfmt 1='Male' 2='Female';
run;

data demog2;
	set demog1;
	sex=put(gender, genfmt.);
run;

/*use outpct to show all the percentage*/
proc freq data=demog2 noprint;
	table trt*sex / outpct out=genderstat;
run;

data genderstat;
	set genderstat;
	ord=3;
	value=cat(count, ' (', strip(put(round(pct_row, .1), 8.1)), '%)');

	if sex='male' then
		subord=1;
	else
		subord=2;
	rename sex=stat;
	drop count percent pct_row pct_col;
run;

/*obtain derived paramenters for race*/
proc format;
	value racefmt 1='White' 2='African American' 3='Hispanic' 4='Asian' 5='Other';
run;

data demog3;
	set demog2;
	racec=put(race, racefmt.);
run;

/*use outpct to show all the percentage*/
proc freq data=demog3 noprint;
	table trt*racec / outpct out=racestat;
run;


data racestat;
	set racestat;
	ord=4;

	if racec='Asian' then
		subord=1;
	else if racec='African American' then
		subord=2;
	else if racec='Hispanic' then
		subord=3;
	else if racec='White' then
		subord=4;
	else if racec='Other' then
		subord=5;
	value=cat(count,' (',strip(put(round(pct_row,.1),8.1)), '%)');
	rename racec=stat;
	drop count percent pct_row pct_col;
run;

/*appending all stats together*/
data allstat;
	length stat $50.;
	set agestat agegroup genderstat racestat;
run;

/*transposing data by treatment groups*/
proc sort data=allstat;
	by ord subord stat;
run;

proc transpose data=allstat out=t_allstats prefix=_;
	var value;
	id trt;
	by ord subord stat;
run;

data final;
	length stat $50.;
	set t_allstats;
	by ord subord;
	output;

	if first.ord then
		do;

			if ord=1 then
				stat='Age (years)';

			if ord=2 then
				stat='Age Group';

			if ord=3 then
				stat='Gender';

			if ord=4 then
				stat='Race';
			subord=0;
			_0='';
			_1='';
			_2='';
			output;
		end;

proc sort data=final;
	by ord subord;
run;

proc sql noprint;
	select count(*) into :placebo from DEMOG1 where trt=0;
	select count(*) into :active from DEMOG1 where trt=1;
	select count(*) into :total from DEMOG1 where trt=2;
quit;
/*removing the leading space in each macro variable*/
%let placebo=&placebo;
%let active=&active;
%let total=&total;


/*constructing the final report*/
title 'Table 1.1';
title2 'Demographic and Baseline Characteristics by Treatment Group';
title3 'Randomized Population';
footnote 'Note: Percentages are based on the number of non-missing values in each treatment group.';

proc report data=final split='|';
	columns ord subord stat _0 _1 _2;
	define ord/noprint order;
	define subord/ noprint order;
	define stat / display width=50 "";
	define _0 /display width=30 "Placebo | (N=&placebo)";
	define _1 /display width=30 "Active Treatment | (N=&active)";
	define _2 /display width=30 "All Patients | (N=&total)";
run;
