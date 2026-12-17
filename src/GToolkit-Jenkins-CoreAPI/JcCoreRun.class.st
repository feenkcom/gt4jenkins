"
{{gtClass:JcCoreRun}} represents a Jenkins build from {{gtClass:JcCoreClient}}. It retains the build summary and lazily loads details, archived {{gtClass:JcCoreArtifact}} objects, {{gtClass:JcCoreStage}} objects, and JUnit test results. Stage objects use the Pipeline Graph View tree when available, with a Stage View fallback. Use {{gtSymbol:refreshStages}} and {{gtSymbol:refreshProblematicTests}} to update those cached views.
"
Class {
	#name : #JcCoreRun,
	#superclass : #Object,
	#traits : 'TJcCoreWebResource',
	#classTraits : 'TJcCoreWebResource classTrait',
	#instVars : [
		'client',
		'jobNames',
		'rawData',
		'details',
		'artifacts',
		'stages',
		'rootStages',
		'stageTreeAvailable',
		'problematicTests',
		'suiteDetails',
		'testSuites',
		'commits',
		'releaseCommits',
		'checksArchive',
		'checksRunners',
		'checksExtractionDirectory'
	],
	#category : #'GToolkit-Jenkins-CoreAPI'
}

{ #category : #'instance creation' }
JcCoreRun class >> client: aClient jobNames: names rawData: aDictionary [
	^ self new
		client: aClient
		jobNames: names
		rawData: aDictionary
]

{ #category : #'instance creation' }
JcCoreRun class >> queuedClient: aClient jobNames: names rawData: aDictionary [
	^ (self
		client: aClient
		jobNames: names
		rawData: aDictionary)
		initializeQueued;
		yourself
]

{ #category : #accessing }
JcCoreRun >> artifactContentsFor: anArtifact [
	| relativePath path |
	relativePath := anArtifact at: 'relativePath' ifAbsent: [ ^ nil ].
	path := client jobPathSegmentsForNames: jobNames.
	path add: self number asString.
	path add: 'artifact'.
	(relativePath findTokens: '/') do: [ :segment | path add: segment ].
	^ [ client getAtPathSegments: path ]
		on: ZnHttpUnsuccessful
		do: [ :error | error response code = 404 ifTrue: [ nil ] ifFalse: [ error pass ] ]
]

{ #category : #accessing }
JcCoreRun >> artifactTree [
	^ JcCoreArtifactTree artifacts: self artifacts
]

{ #category : #artifacts }
JcCoreRun >> artifactUrlFor: anArtifact [
	| path url |
	path := anArtifact at: 'relativePath' ifAbsent: [ ^ nil ].
	url := client baseUrl copy.
	(client jobPathSegmentsForNames: jobNames)
		do: [ :segment | url addPathSegment: segment ].
	url addPathSegment: self number asString.
	url addPathSegment: 'artifact'.
	(path findTokens: '/') do: [ :segment | url addPathSegment: segment ].
	^ url asString
]

{ #category : #artifacts }
JcCoreRun >> artifacts [
	| path response |
	artifacts
		ifNil: [ path := client jobPathSegmentsForNames: jobNames.
			path add: self number asString.
			response := client
					getJsonAtPathSegments: path
					tree: 'artifacts[fileName,relativePath]'.
			artifacts := (response at: 'artifacts' ifAbsent: [ #() ])
					collect: [ :each | JcCoreArtifact run: self rawData: each ] ].
	^ artifacts
]

{ #category : #artifacts }
JcCoreRun >> artifactsArchiveFileName [
	| jobName |
	jobName := '-' join: jobNames.
	jobName := jobName
			collect: [ :each | 
				(each isAlphaNumeric or: [ '-_.' includes: each ])
					ifTrue: [ each ]
					ifFalse: [ $- ] ].
	^ jobName , '-' , self number asString , '-artifacts.zip'
]

{ #category : #accessing }
JcCoreRun >> building [
	^ rawData at: 'building' ifAbsent: [ self detailAt: 'building' ]
]

{ #category : #accessing }
JcCoreRun >> caseDetailsAtSuite: aSuiteIndex case: aCaseIndex [
	| cases |
	suiteDetails ifNil: [ suiteDetails := Dictionary new ].
	cases := suiteDetails
			at: aSuiteIndex
			ifAbsentPut: [ self fetchSuiteCasesAt: aSuiteIndex ].
	^ cases at: aCaseIndex ifAbsent: [ Dictionary new ]
]

{ #category : #'checks runners' }
JcCoreRun >> checksArchive [
	^ (checksArchive isNotNil and: [ checksArchive exists ])
		ifTrue: [ checksArchive ]
		ifFalse: [ checksArchive := self downloadArtifacts ]
]

{ #category : #'checks runners' }
JcCoreRun >> checksArchive: aFileReference [
	checksArchive := aFileReference.
	checksRunners := nil.
	checksExtractionDirectory := nil
]

{ #category : #'checks runners' }
JcCoreRun >> checksExtractionDirectory [
	^ checksExtractionDirectory
		ifNil: [ | identity |
			identity := STON
					toString: {client baseUrl asString.
							jobNames.
							self number}.
			checksExtractionDirectory := FileLocator temp / 'jenkins-checks-runners'
					/ (SHA256 hashMessage: identity) hex / self number asString
					/ UUID new asString ]
]

{ #category : #'checks runners' }
JcCoreRun >> checksRunners [
	^ checksRunners
		ifNil: [ checksRunners := (self artifacts
					select: [ :each | (each name beginsWith: 'rlChecksRunner-') and: [ each name endsWith: '.ston' ] ])
					collect: [ :each | JcCoreChecksRunnerSnapshot new run: self artifact: each ] ]
]

{ #category : #accessing }
JcCoreRun >> client [
	^ client
]

{ #category : #initialization }
JcCoreRun >> client: aClient jobNames: names rawData: aDictionary [
	client := aClient.
	jobNames := names asArray.
	rawData := aDictionary.
	details := nil.
	artifacts := nil.
	stages := nil.
	rootStages := nil.
	stageTreeAvailable := nil.
	problematicTests := nil.
	suiteDetails := nil.
	testSuites := nil.
	commits := nil.
	releaseCommits := nil.
	^ self
]

{ #category : #accessing }
JcCoreRun >> commits [
	^ commits ifNil: [ self refreshCommits ]
]

{ #category : #details }
JcCoreRun >> detailAt: aKey [
	^ self details at: aKey ifAbsent: [ nil ]
]

{ #category : #details }
JcCoreRun >> details [
	| path |
	details
		ifNil: [ path := client jobPathSegmentsForNames: jobNames.
			path add: self number asString.
			details := client
					getJsonAtPathSegments: path
					tree: 'number,result,timestamp,duration,url,building' ].
	^ details
]

{ #category : #artifacts }
JcCoreRun >> downloadArtifacts [
	^ self downloadArtifactsTo: FileLocator downloads
]

{ #category : #artifacts }
JcCoreRun >> downloadArtifactsTo: aDirectory [
	| target segments |
	target := (aDirectory / self artifactsArchiveFileName) nextVersion.
	segments := (client jobPathSegmentsForNames: jobNames)
			, {self number asString.
					'artifact'.
					'*zip*'.
					'archive.zip'}.
	checksArchive := client downloadAtPathSegments: segments to: target.
	^ checksArchive
]

{ #category : #accessing }
JcCoreRun >> duration [
	^ rawData at: 'duration' ifAbsent: [ self detailAt: 'duration' ]
]

{ #category : #accessing }
JcCoreRun >> durationText [
	| start milliseconds |
	(self isQueued or: [ self building = true ])
		ifTrue: [ start := self startTime
					ifNil: [ ^ self isQueued ifTrue: [ 'QUEUED' ] ifFalse: [ 'RUNNING' ] ].
			^ (DateAndTime now - start) asSeconds seconds humanReadablePrintString ].
	milliseconds := self duration.
	^ milliseconds
		ifNil: [ '' ]
		ifNotNil: [ milliseconds milliSeconds humanReadablePrintString ]
]

{ #category : #accessing }
JcCoreRun >> fetchSuiteCasesAt: aSuiteIndex [
	| path response suites |
	path := client jobPathSegmentsForNames: jobNames.
	path add: self number asString.
	path add: 'testReport'.
	path add: 'api'.
	path add: 'json'.
	response := [ client
			getJsonAtPathSegments: path
			query: (Dictionary new
					at: 'tree'
						put: 'suites[cases[className,name,status,errorDetails,errorStackTrace,skippedMessage]]{'
								, (aSuiteIndex - 1) asString , ',' , aSuiteIndex asString , '}';
					yourself) ]
			on: ZnHttpUnsuccessful
			do: [ :error | error response code = 404 ifTrue: [ Dictionary new ] ifFalse: [ error pass ] ].
	suites := response at: 'suites' ifAbsent: [ #() ].
	^ suites isEmpty
		ifTrue: [ #() ]
		ifFalse: [ suites first at: 'cases' ifAbsent: [ #() ] ]
]

{ #category : #accessing }
JcCoreRun >> getJsonAtNodeId: aNodeId suffix: aCollection [
	| path |
	path := client jobPathSegmentsForNames: jobNames.
	path add: self number asString.
	path add: 'execution'.
	path add: 'node'.
	path add: aNodeId asString.
	path addAll: aCollection.
	^ client getJsonAtPathSegments: path
]

{ #category : #views }
JcCoreRun >> gtArtifactsFor: aView [
	<gtView>
	^ aView columnedTree
		title: 'Artifacts';
		question: 'Which files did this Jenkins build archive?';
		priority: 40;
		items: [ self artifactTree roots ];
		children: [ :node | node sortedChildren ];
		column: 'Name' text: [ :node | node name ];
		column: 'Path' text: [ :node | node path ];
		column: 'Download URL' text: [ :node | node url ];
		expandUpTo: 1
]

{ #category : #'checks runners' }
JcCoreRun >> gtChecksRunnersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Checks runners';
		question: 'Which archived checks runner snapshots can I inspect?';
		priority: 39;
		items: [ self checksRunners ];
		column: 'Platform' text: [ :each | each platformName ];
		column: 'Snapshot' text: [ :each | each name ];
		column: 'Artifact path' text: [ :each | each path ];
		send: [ :each | each runner ]
]

{ #category : #views }
JcCoreRun >> gtCommitsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Commits';
		question: 'Which commits did Jenkins pick up in this build?';
		priority: 53;
		items: [ self commits ];
		column: 'Commit'
			text: [ :each | each shortId ]
			width: 80;
		column: 'Repository'
			text: [ :each | each repositoryName ]
			width: 160;
		column: 'Message' text: [ :each | each summary ];
		column: 'Author'
			text: [ :each | each authorName ]
			width: 140;
		column: 'Time'
			text: [ :each | 
				each timestamp
					ifNil: [ '' ]
					ifNotNil: [ :t | t asDate printString , ' ' , t asTime print24 ] ]
			width: 150;
		actionButtonIcon: BrGlamorousVectorIcons refresh
			tooltip: 'Refresh commits'
			action: [ :button :tab | 
				self refreshCommits.
				tab viewContentElement phlow update ]
]

{ #category : #'gt - views' }
JcCoreRun >> gtDetailsFor: aView [
	<gtView>
	^ aView forward
		title: 'Details';
		question: 'What is the current state and timing of this Jenkins build?';
		priority: 20;
		object: [ self details ];
		view: #gtTreeFor:context:
]

{ #category : #printing }
JcCoreRun >> gtDisplayOn: aStream [
	aStream
		nextPut: $#;
		nextPutAll: self number asString
]

{ #category : #views }
JcCoreRun >> gtProblematicTestsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Problematic tests';
		question: 'Which JUnit tests failed or were skipped in this build?';
		priority: 50;
		items: [ self problematicTests ];
		column: 'Status'
			icon: [ :case | case statusIcon ]
			width: 50;
		column: 'Class' text: [ :case | case shortClassName ];
		column: 'Test' text: [ :case | case name ];
		column: 'Stage'
			text: [ :case | case stageNames ifEmpty: [ '' ] ifNotEmpty: [ :names | names first ] ];
		actionButtonIcon: BrGlamorousVectorIcons refresh
			tooltip: 'Refresh tests'
			action: [ :button :tab | 
				self refreshProblematicTests.
				tab viewContentElement phlow update ]
]

{ #category : #'gt - views' }
JcCoreRun >> gtRawDataFor: aView [
	<gtView>
	^ aView forward
		title: 'Raw data';
		question: 'What summary JSON data created this Jenkins build?';
		priority: 90;
		object: [ self rawData ];
		view: #gtTreeFor:context:
]

{ #category : #views }
JcCoreRun >> gtReleaseCommitsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Release commits';
		question: 'Which commits of all repositories did this release build find as new?';
		priority: 54;
		items: [ self releaseCommits ];
		column: 'Commit'
			text: [ :each | each shortId ]
			width: 80;
		column: 'Repository'
			text: [ :each | each repositoryName ]
			width: 160;
		column: 'Message' text: [ :each | each summary ];
		column: 'Author'
			text: [ :each | each authorName ]
			width: 140;
		column: 'Time'
			text: [ :each | 
				each timestamp
					ifNil: [ '' ]
					ifNotNil: [ :t | t asDate printString , ' ' , t asTime print24 ] ]
			width: 150;
		actionButtonIcon: BrGlamorousVectorIcons refresh
			tooltip: 'Refresh release commits'
			action: [ :button :tab | 
				self refreshReleaseCommits.
				tab viewContentElement phlow update ]
]

{ #category : #views }
JcCoreRun >> gtScripterArtifactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Scripter artifacts';
		question: 'Which scripter screenshots and event logs did this build archive?';
		priority: 45;
		items: [ self scripterArtifacts ];
		column: 'Platform'
			text: [ :artifact | artifact platformName ]
			width: 250;
		column: 'Example'
			text: [ :artifact | artifact scripterClassName , '>>#' , artifact scripterSelector ];
		column: 'File' text: [ :artifact | artifact name ]
]

{ #category : #views }
JcCoreRun >> gtStagesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Stages';
		question: 'Which stages did this Jenkins Pipeline build run?';
		priority: 30;
		items: [ self stages ];
		column: 'Status'
			icon: [ :stage | stage statusIcon ]
			width: 50;
		column: 'Stage' text: [ :stage | stage name ];
		column: 'Parent'
			text: [ :stage | stage parent ifNil: [ '' ] ifNotNil: [ stage parent name ] ];
		column: 'Duration' text: [ :stage | stage durationText ];
		actionButtonIcon: BrGlamorousVectorIcons refresh
			tooltip: 'Refresh stages'
			action: [ :button :tab | 
				self refreshStages.
				tab viewContentElement phlow update ]
]

{ #category : #views }
JcCoreRun >> gtStagesMapFor: aView [
	<gtView>
	^ aView mondrian
		title: 'Stages map';
		question: 'How do the stages and parallel branches of this build connect?';
		priority: 25;
		painting: [ :mondrian | 
			| edges |
			edges := self stageEdges.
			mondrian nodes
				shape: [ :stage | stage cardElement ];
				with: self stages.
			mondrian edges
				shape: [ :edge | 
					BlSigmoidElement new
						zIndex: 0;
						beVertical;
						bendingPoint: 0.3;
						sharpness: 0.1;
						border: (BlBorder paint: (Color gray alpha: 0.2) width: 2) ];
				fromCenterBottom;
				toCenterTop;
				connect: edges
					from: #key
					to: #value.
			edges isEmpty
				ifTrue: [ mondrian layout horizontal ]
				ifFalse: [ mondrian layout dominanceTree
						nodesAlignment: GtGradTreeNodesCenterAlignment new;
						levelDistance: 20;
						nodeDistance: 20 ] ];
		actionButtonIcon: BrGlamorousVectorIcons refresh
			tooltip: 'Refresh stages'
			action: [ :button :tab | 
				self refreshStages.
				tab viewContentElement phlow update ]
]

{ #category : #views }
JcCoreRun >> gtTestSuitesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Test suites';
		question: 'Which JUnit suites ran in this build and which were the slowest?';
		priority: 52;
		items: [ self testSuites
				asSortedCollection: [ :a :b | a durationSeconds >= b durationSeconds ] ];
		column: 'Suite' text: [ :suite | suite name ];
		column: 'Stage' text: [ :suite | suite stageName ];
		column: 'Duration'
			text: [ :suite | suite durationText ]
			width: 100;
		actionButtonIcon: BrGlamorousVectorIcons refresh
			tooltip: 'Refresh suites'
			action: [ :button :tab | 
				self refreshTestSuites.
				tab viewContentElement phlow update ]
]

{ #category : #accessing }
JcCoreRun >> hasStageTree [
	self rootStages.
	^ stageTreeAvailable == true
]

{ #category : #initialization }
JcCoreRun >> initializeQueued [
	details := Dictionary new.
	artifacts := #().
	stages := #().
	rootStages := #().
	stageTreeAvailable := false.
	problematicTests := #().
	testSuites := #()
]

{ #category : #accessing }
JcCoreRun >> isQueued [
	^ (rawData at: 'queued' ifAbsent: [ false ]) == true
]

{ #category : #accessing }
JcCoreRun >> jobNames [
	^ jobNames
]

{ #category : #accessing }
JcCoreRun >> number [
	^ rawData at: 'number'
]

{ #category : #accessing }
JcCoreRun >> problematicTests [
	^ problematicTests ifNil: [ self refreshProblematicTests ]
]

{ #category : #accessing }
JcCoreRun >> queuedReason [
	^ rawData at: 'why' ifAbsent: [ nil ]
]

{ #category : #accessing }
JcCoreRun >> rawData [
	^ rawData
]

{ #category : #accessing }
JcCoreRun >> refreshCommits [
	| path response buildDataActions |
	self isQueued
		ifTrue: [ commits := #().
			^ commits ].
	path := client jobPathSegmentsForNames: jobNames.
	path add: self number asString.
	path add: 'api'.
	path add: 'json'.
	response := [ client
			getJsonAtPathSegments: path
			tree: 'actions[remoteUrls,lastBuiltRevision[SHA1]],changeSets[kind,items[commitId,msg,author[fullName],timestamp,paths[file,editType]]]' ]
			on: ZnHttpUnsuccessful
			do: [ :error | error response code = 404 ifTrue: [ Dictionary new ] ifFalse: [ error pass ] ].
	response := response ifNil: [ Dictionary new ].
	buildDataActions := (response at: 'actions' ifAbsent: [ #() ])
			select: [ :each | each includesKey: 'remoteUrls' ].
	commits := (response at: 'changeSets' ifAbsent: [ #() ])
			flatCollect: [ :changeSet | 
				| items url |
				items := changeSet at: 'items' ifAbsent: [ #() ].
				url := self
						repositoryUrlIn: buildDataActions
						forCommitIds: (items collect: [ :each | each at: 'commitId' ifAbsent: [ '' ] ]).
				items
					collect: [ :each | 
						JcCoreCommit
							run: self
							rawData: each
							repositoryUrl: url ] ].
	^ commits asArray
]

{ #category : #accessing }
JcCoreRun >> refreshProblematicTests [
	| path response suites newTests |
	suiteDetails := Dictionary new.
	self building = true
		ifTrue: [ problematicTests := #().
			^ problematicTests ].
	path := client jobPathSegmentsForNames: jobNames.
	path add: self number asString.
	path add: 'testReport'.
	path add: 'api'.
	path add: 'json'.
	response := [ client
			getJsonAtPathSegments: path
			query: (Dictionary new
					at: 'tree'
						put: 'suites[name,nodeId,enclosingBlockNames,cases[className,name,status]]';
					yourself) ]
			on: ZnHttpUnsuccessful
			do: [ :error | error response code = 404 ifTrue: [ Dictionary new ] ifFalse: [ error pass ] ].
	suites := response at: 'suites' ifAbsent: [ #() ].
	newTests := OrderedCollection new.
	suites
		doWithIndex: [ :suite :suiteIndex | 
			(suite at: 'cases' ifAbsent: [ #() ])
				doWithIndex: [ :each :caseIndex | 
					(JcCoreTestCase problematicStatuses
						includes: (each at: 'status' ifAbsent: [ '' ]))
						ifTrue: [ newTests
								add: (JcCoreTestCase
										run: self
										suiteIndex: suiteIndex
										caseIndex: caseIndex
										suiteData: suite
										rawData: each) ] ] ].
	problematicTests := newTests asArray.
	^ problematicTests
]

{ #category : #accessing }
JcCoreRun >> refreshReleaseCommits [
	| json |
	json := self releaseCommitsArtifact ifNotNil: [ :artifact | artifact data ].
	releaseCommits := json isEmptyOrNil
			ifTrue: [ #() ]
			ifFalse: [ ((NeoJSONReader fromString: json) at: 'commits' ifAbsent: [ #() ])
					collect: [ :each | 
						JcCoreReleaseCommit
							run: self
							rawData: each
							repositoryUrl: (each at: 'repositoryUrl' ifAbsent: [ nil ]) ]
					as: Array ].
	^ releaseCommits
]

{ #category : #accessing }
JcCoreRun >> refreshStages [
	| path graph fallback rootData newRoots newStages |
	path := client jobPathSegmentsForNames: jobNames.
	path add: self number asString.
	graph := [ client
			getJsonAtPathSegments: (path copy
					add: 'stages';
					add: 'tree';
					yourself) ]
			on: ZnHttpUnsuccessful
			do: [ :error | error response code = 404 ifTrue: [ nil ] ifFalse: [ error pass ] ].
	rootData := graph
			ifNil: [ fallback := [ client
						getJsonAtPathSegments: (path copy
								add: 'wfapi';
								add: 'describe';
								yourself) ]
						on: ZnHttpUnsuccessful
						do: [ :error | error response code = 404 ifTrue: [ Dictionary new ] ifFalse: [ error pass ] ].
				fallback at: 'stages' ifAbsent: [ #() ] ]
			ifNotNil: [ (graph at: 'data' ifAbsent: [ Dictionary new ])
					at: 'stages'
					ifAbsent: [ #() ] ].
	newRoots := rootData
			collect: [ :each | 
				JcCoreStage
					run: self
					parent: nil
					rawData: each ].
	newStages := newRoots flatCollect: [ :each | each allStages ].
	stageTreeAvailable := graph notNil.
	rootStages := newRoots.
	stages := newStages.
	^ stages
]

{ #category : #'test report' }
JcCoreRun >> refreshTestSuites [
	| path response |
	self building = true
		ifTrue: [ testSuites := #().
			^ testSuites ].
	path := client jobPathSegmentsForNames: jobNames.
	path add: self number asString.
	path add: 'testReport'.
	path add: 'api'.
	path add: 'json'.
	response := [ client
			getJsonAtPathSegments: path
			query: (Dictionary new
					at: 'tree' put: 'suites[name,nodeId,enclosingBlockNames,duration]';
					yourself) ]
			on: ZnHttpUnsuccessful
			do: [ :error | error response code = 404 ifTrue: [ Dictionary new ] ifFalse: [ error pass ] ].
	testSuites := ((response at: 'suites' ifAbsent: [ #() ])
			collect: [ :each | JcCoreTestSuite run: self rawData: each ]) asArray.
	^ testSuites
]

{ #category : #accessing }
JcCoreRun >> releaseCommits [
	"The commits that the release found as new in all its repositories, in release order. Empty if the build did not compute them."

	^ releaseCommits ifNil: [ self refreshReleaseCommits ]
]

{ #category : #accessing }
JcCoreRun >> releaseCommitsArtifact [
	"The file with the new commits of all repositories of the release, written by the release build. It is missing for builds that did not compute them."

	^ self isQueued
		ifFalse: [ self artifacts
				detect: [ :each | each path = 'gt-releaser/newcommits.json' ]
				ifNone: [ nil ] ]
]

{ #category : #accessing }
JcCoreRun >> repositoryUrlIn: buildDataActions forCommitIds: commitIds [
	^ buildDataActions
		detect: [ :each | 
			commitIds
				includes: (((each at: 'lastBuiltRevision' ifAbsent: [ nil ]) ifNil: [ Dictionary new ])
						at: 'SHA1'
						ifAbsent: [ nil ]) ]
		ifFound: [ :each | 
			(each at: 'remoteUrls' ifAbsent: [ #() ])
				ifEmpty: [ nil ]
				ifNotEmpty: [ :urls | urls first ] ]
		ifNone: [ buildDataActions size = 1
				ifTrue: [ (buildDataActions first at: 'remoteUrls' ifAbsent: [ #() ])
						ifEmpty: [ nil ]
						ifNotEmpty: [ :urls | urls first ] ] ]
]

{ #category : #accessing }
JcCoreRun >> result [
	^ rawData at: 'result' ifAbsent: [ self detailAt: 'result' ]
]

{ #category : #accessing }
JcCoreRun >> resultBackgroundColor [
	self isQueued ifTrue: [ ^ BrGlamorousColors lightBorderColor ].
	self building = true ifTrue: [ ^ BrGlamorousColors primaryBorderColor ].
	self result = 'SUCCESS' ifTrue: [ ^ BrGlamorousColors successBackgroundColor ].
	self result = 'FAILURE' ifTrue: [ ^ BrGlamorousColors errorBackgroundColor ].
	self result = 'UNSTABLE' ifTrue: [ ^ BrGlamorousColors failureBackgroundColor ].
	^ BrGlamorousColors lightBorderColor
]

{ #category : #accessing }
JcCoreRun >> resultText [
	self isQueued ifTrue: [ ^ 'QUEUED' ].
	self building = true ifTrue: [ ^ 'RUNNING' ].
	^ self result ifNil: [ 'UNKNOWN' ]
]

{ #category : #accessing }
JcCoreRun >> rootStages [
	rootStages ifNil: [ self refreshStages ].
	^ rootStages
]

{ #category : #accessing }
JcCoreRun >> scripterArtifacts [
	^ self artifacts select: [ :each | each isScripterArtifact ]
]

{ #category : #accessing }
JcCoreRun >> scripterArtifactsForTestCase: aTestCase [
	| target |
	target := (self stageForTestCase: aTestCase)
			ifNotNil: [ :stage | stage agentTarget ].
	^ self scripterArtifacts
		select: [ :each | 
			each scripterClassName = aTestCase shortClassName
				and: [ each scripterSelector = aTestCase name
						and: [ target isNil or: [ each pathSegments includes: target ] ] ] ]
]

{ #category : #accessing }
JcCoreRun >> stageEdges [
	| edges previousExits |
	self hasStageTree ifFalse: [ ^ #() ].
	edges := OrderedCollection new.
	previousExits := #().
	self rootStages
		do: [ :stage | 
			stage addEdgesTo: edges.
			previousExits do: [ :exit | edges add: exit -> stage ].
			previousExits := stage exitStages ].
	^ edges asArray
]

{ #category : #accessing }
JcCoreRun >> stageForTestCase: aTestCase [
	| names |
	names := aTestCase stageNames.
	names isEmpty ifTrue: [ ^ nil ].
	^ self stages
		detect: [ :each | each name = names first and: [ each includesTestCase: aTestCase ] ]
		ifNone: [ nil ]
]

{ #category : #accessing }
JcCoreRun >> stages [
	^ stages ifNil: [ self refreshStages ]
]

{ #category : #accessing }
JcCoreRun >> startTime [
	| milliseconds |
	milliseconds := self timestamp.
	^ milliseconds ifNotNil: [ DateAndTime fromUnixTime: milliseconds // 1000 ]
]

{ #category : #accessing }
JcCoreRun >> startTimeText [
	| time |
	time := self startTime.
	^ time
		ifNil: [ '' ]
		ifNotNil: [ String
				streamContents: [ :stream | time asLocal printSeparateDateAndTimeOn: stream ] ]
]

{ #category : #'gt - views' }
JcCoreRun >> statusIcon [
	^ BlElement new
		geometry: BlCircleGeometry new;
		background: self resultBackgroundColor;
		size: 10 @ 10
]

{ #category : #'test report' }
JcCoreRun >> testSuites [
	^ testSuites ifNil: [ self refreshTestSuites ]
]

{ #category : #'test report' }
JcCoreRun >> testSuitesForStage: aStage [
	^ self testSuites
		select: [ :each | aStage includesStageNames: each stageNames ]
]

{ #category : #accessing }
JcCoreRun >> timestamp [
	^ rawData at: 'timestamp' ifAbsent: [ self detailAt: 'timestamp' ]
]

{ #category : #accessing }
JcCoreRun >> url [
	^ rawData at: 'url' ifAbsent: [ self detailAt: 'url' ]
]

{ #category : #urls }
JcCoreRun >> webUrl [
	^ client
		webUrlForPathSegments: (client jobPathSegmentsForNames: jobNames) , {self number asString}
]
