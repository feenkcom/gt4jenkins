"
Offline examples for {{gtClass:JcCoreJob}} and {{gtClass:JcCoreRun}}, including nested folders and incomplete builds.
"
Class {
	#name : #JcCoreModelExamples,
	#superclass : #Object,
	#category : #'GToolkit-Jenkins-CoreAPI-Examples'
}

{ #category : #examples }
JcCoreModelExamples >> artifactContentsCached [
	<gtExample>
	| client run artifact requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			self
				assert: url asString
				equals: 'https://jenkins.example/ci/job/folder/job/feature%2Fx/7/artifact/logs/build%20output.txt'.
			'Build output' ].
	run := JcCoreRun
			client: client
			jobNames: #('folder' 'feature/x')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	artifact := JcCoreArtifact
			run: run
			rawData: (Dictionary new
					at: 'fileName' put: 'build output.txt';
					at: 'relativePath' put: 'logs/build output.txt';
					yourself).
	self assert: artifact data equals: 'Build output'.
	self assert: artifact data equals: 'Build output'.
	self assert: requests equals: 1.
	^ artifact
]

{ #category : #examples }
JcCoreModelExamples >> buildHistoryWithStatuses [
	<gtExample>
	| client job runs requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			self
				assert: (url queryAt: 'tree')
				equals: 'builds[number,url,result,building,duration,timestamp]'.
			'{"builds":[{"number":7,"url":"https://jenkins.example/job/demo/7/","result":"SUCCESS","building":false,"duration":1200,"timestamp":1730000000000},{"number":8,"url":"https://jenkins.example/job/demo/8/","result":null,"building":true,"duration":0,"timestamp":1730000001000},{"number":9,"url":"https://jenkins.example/job/demo/9/","result":null,"building":false,"duration":null,"timestamp":null}]}' ].
	job := JcCoreJob
			client: client
			names: #('demo')
			rawData: (Dictionary new
					at: 'name' put: 'demo';
					yourself).
	runs := job builds.
	self assert: runs size equals: 3.
	self assert: runs first resultText equals: 'SUCCESS'.
	self assert: runs first durationText isEmpty not.
	self assert: runs first startTimeText isEmpty not.
	self assert: runs second resultText equals: 'RUNNING'.
	self assert: runs second resultBackgroundColor notNil.
	self assert: runs third resultText equals: 'UNKNOWN'.
	self assert: runs third durationText equals: ''.
	self assert: runs third startTimeText equals: ''.
	self assert: requests equals: 1.
	^ job
]

{ #category : #examples }
JcCoreModelExamples >> buildStatusIconScripter [
	<gtExample>
	<return: #BlScripter>
	| scripter run |
	run := self buildHistoryWithStatuses builds first.
	scripter := BlScripter new.
	scripter element: run statusIcon.
	self assert: (scripter element isKindOf: BlElement).
	^ scripter
]

{ #category : #examples }
JcCoreModelExamples >> buildWithArtifacts [
	<gtExample>
	| client run requests artifact |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			self
				assert: url asString
				equals: 'https://jenkins.example/ci/job/folder/job/feature%2Fx/7/api/json?tree=artifacts%5BfileName,relativePath%5D'.
			'{"artifacts":[{"fileName":"build output.txt","relativePath":"logs/build output.txt"}]}' ].
	run := JcCoreRun
			client: client
			jobNames: #('folder' 'feature/x')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	artifact := run artifacts first.
	self assert: artifact class equals: JcCoreArtifact.
	self assert: artifact name equals: 'build output.txt'.
	self assert: artifact path equals: 'logs/build output.txt'.
	self
		assert: artifact url
		equals: 'https://jenkins.example/ci/job/folder/job/feature%2Fx/7/artifact/logs/build%20output.txt'.
	self assert: run artifacts first == artifact.
	self assert: requests equals: 1.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> buildWithLegacyStages [
	<gtExample>
	| client run requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			url pathSegments last = 'tree'
				ifTrue: [ (ZnHttpUnsuccessful response: (ZnResponse notFound: url)) signal ]
				ifFalse: [ '{"stages":[{"id":"1","name":"Build","status":"SUCCESS","durationMillis":1000}]}' ] ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	self assert: run stages first name equals: 'Build'.
	self assert: run stages first durationMillis equals: 1000.
	self assert: run rootStages size equals: 1.
	self assert: requests equals: 2.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> buildWithParallelStages [
	<gtExample>
	| client run roots parallel branch |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | '{"status":"ok","data":{"complete":true,"stages":[{"id":"1","name":"Build","state":"success","children":[]},{"id":"2","name":"Parallel","type":"PARALLEL_BLOCK","state":"success","children":[{"id":"3","name":"Linux","type":"PARALLEL","isSequential":false,"children":[{"id":"4","name":"Test Linux","state":"success","children":[]}]},{"id":"5","name":"Mac","type":"PARALLEL","isSequential":false,"children":[]}]},{"id":"6","name":"Deploy","state":"success","children":[]}]}}' ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	roots := run rootStages.
	self assert: roots size equals: 3.
	parallel := roots second.
	self assert: parallel isParallel.
	self assert: parallel children size equals: 2.
	branch := parallel children first.
	self assert: branch parent == parallel.
	self assert: branch children first parent == branch.
	self assert: run stages size equals: 6.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> buildWithProblematicTests [
	<gtExample>
	| client run requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			self
				assert: (url asString includesSubstring: '/job/main/7/testReport/api/json?tree=').
			'{"suites":[{"cases":[{"className":"Demo","name":"passes","status":"PASSED"},{"className":"Demo","name":"fails","status":"FAILED"},{"className":"Demo","name":"skips","status":"SKIPPED"}]}]}' ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					at: 'building' put: false;
					yourself).
	self assert: run problematicTests size equals: 2.
	self assert: run problematicTests first name equals: 'fails'.
	self assert: run problematicTests first stageNames isEmpty.
	self assert: requests equals: 1.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> buildWithStages [
	<gtExample>
	| client run requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			self
				assert: url asString
				equals: 'https://jenkins.example/ci/job/folder/job/main/7/stages/tree'.
			'{"status":"ok","data":{"complete":true,"stages":[{"id":"1","name":"Build","state":"success","totalDurationMillis":1200,"children":[]},{"id":"2","name":"Test","state":"failed","totalDurationMillis":3000,"children":[]}]}}' ].
	run := JcCoreRun
			client: client
			jobNames: #('folder' 'main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	self assert: run stages size equals: 2.
	self assert: run stages first class equals: JcCoreStage.
	self assert: run stages last status equals: 'FAILED'.
	self assert: run rootStages size equals: 2.
	self assert: requests equals: 1.
	self assert: run refreshStages size equals: 2.
	self assert: requests equals: 2.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> buildWithTestCases [
	<gtExample>
	<return: #JcCoreRun>
	| log run cases failed |
	log := OrderedCollection new.
	run := self reportRunLoggingTo: log.
	cases := run problematicTests.
	self assert: cases size equals: 3.
	self assert: (cases collect: #class) asSet asArray equals: {JcCoreTestCase}.
	self
		assert: (cases collect: #status) asArray
		equals: #('FAILED' 'SKIPPED' 'FAILED').
	failed := cases first.
	self assert: failed gtDisplayString equals: 'DemoExamples>>#fails'.
	self assert: failed isFailed.
	self assert: cases second isSkipped.
	self assert: failed stageNames asArray equals: #('Test Mac' 'Agent (arm-x)').
	self assert: log size equals: 1.
	self assert: run problematicTests == cases.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> buildWithoutArtifacts [
	<gtExample>
	| client run requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			'{}' ].
	run := JcCoreRun
			client: client
			jobNames: #('demo')
			rawData: (Dictionary new
					at: 'number' put: 8;
					yourself).
	self assert: run artifacts isEmpty.
	self assert: run artifacts isEmpty.
	self assert: requests equals: 1.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> buildWithoutStages [
	<gtExample>
	| client run requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			(ZnHttpUnsuccessful response: (ZnResponse notFound: url)) signal ].
	run := JcCoreRun
			client: client
			jobNames: #('freestyle')
			rawData: (Dictionary new
					at: 'number' put: 1;
					yourself).
	self assert: run stages isEmpty.
	self assert: run rootStages isEmpty.
	self assert: run stages isEmpty.
	self assert: requests equals: 2.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> buildWithoutTestReport [
	<gtExample>
	| client run requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			(ZnHttpUnsuccessful response: (ZnResponse notFound: url)) signal ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					at: 'building' put: false;
					yourself).
	self assert: run problematicTests isEmpty.
	self assert: run problematicTests isEmpty.
	self assert: requests equals: 1.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> buildsCachedUntilRefresh [
	<gtExample>
	| client job requests initial refreshed |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example'.
	client
		responseProvider: [ :url | 
			self
				assert: (url queryAt: 'tree')
				equals: 'builds[number,url,result,building,duration,timestamp]'.
			requests := requests + 1.
			requests = 1
				ifTrue: [ '{"builds":[{"number":7,"url":"https://jenkins.example/job/demo/7/"}]}' ]
				ifFalse: [ '{"builds":[{"number":8,"url":"https://jenkins.example/job/demo/8/"}]}' ] ].
	job := JcCoreJob
			client: client
			names: #('demo')
			rawData: (Dictionary new
					at: 'name' put: 'demo';
					yourself).
	initial := job builds.
	self assert: initial first number equals: 7.
	self assert: job builds == initial.
	self assert: requests equals: 1.
	refreshed := job refreshBuilds.
	self assert: refreshed first number equals: 8.
	self assert: refreshed ~~ initial.
	self assert: job builds == refreshed.
	self assert: requests equals: 2.
	^ job
]

{ #category : #examples }
JcCoreModelExamples >> commitFileDiffs [
	<gtExample>
	<return: #JcCoreCommit>
	| client run commit requests file text |
	requests := OrderedCollection new.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests add: url asString.
			'{"files":[{"filename":"a.txt","patch":"@@ -1,2 +1,2 @@\n same\n-old\n+new"},{"filename":"b.png"}]}' ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	commit := JcCoreCommit
			run: run
			rawData: (Dictionary new
					at: 'commitId' put: 'abcdef123456';
					at: 'paths'
						put: {Dictionary new
									at: 'file' put: 'a.txt';
									at: 'editType' put: 'edit';
									yourself.
								Dictionary new
									at: 'file' put: 'b.png';
									at: 'editType' put: 'add';
									yourself};
					yourself)
			repositoryUrl: 'git@github.com:feenkcom/gtoolkit.git'.
	self assert: commit files size equals: 2.
	self assert: commit files first class equals: JcCoreCommitFile.
	self assert: requests isEmpty.
	file := commit files first.
	self assert: file gtDisplayString equals: 'edit a.txt'.
	self assert: (file patch beginsWith: '@@').
	self
		assert: requests asArray
		equals: #('https://api.github.com/repos/feenkcom/gtoolkit/commits/abcdef123456').
	text := file patchText.
	self assert: text asString equals: file patch.
	self assert: (text attributesAt: text size) isEmpty not.
	self assert: commit files last patch isNil.
	self assert: commit files last patchText asString isString.
	self assert: requests size equals: 1.
	self
		assert: (file gtDiffFor: GtPhlowEmptyView new) class
		equals: GtPhlowTextEditorView.
	^ commit
]

{ #category : #examples }
JcCoreModelExamples >> commitFileWithoutRepository [
	<gtExample>
	<return: #JcCoreCommitFile>
	| run commit requests |
	requests := 0.
	run := JcCoreRun
			client: (JcCoreClient new
					baseUrl: 'https://jenkins.example/';
					responseProvider: [ :url | requests := requests + 1 ];
					yourself)
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	commit := JcCoreCommit
			run: run
			rawData: (Dictionary new
					at: 'paths'
						put: {Dictionary new
									at: 'file' put: 'a.txt';
									yourself};
					yourself).
	self assert: commit files first patch isNil.
	self assert: requests equals: 0.
	self assert: (commit files first patchText asString beginsWith: 'No diff').
	^ commit files first
]

{ #category : #examples }
JcCoreModelExamples >> commitRepositoryNames [
	<gtExample>
	<return: #JcCoreCommit>
	| run commit client |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	commit := JcCoreCommit
			run: run
			rawData: (Dictionary new
					at: 'commitId' put: 'abcdef123456';
					at: 'msg' put: 'Subject';
					yourself)
			repositoryUrl: 'https://github.com/feenkcom/gt4jenkins.git'.
	self assert: commit repositoryName equals: 'feenkcom/gt4jenkins'.
	commit repositoryUrl: 'git@host.example:team/repo'.
	self assert: commit repositoryName equals: 'team/repo'.
	self assert: (commit webUrl endsWith: '/7/changes').
	commit repositoryUrl: nil.
	self assert: commit repositoryName equals: ''.
	self assert: commit message equals: 'Subject'.
	^ commit
]

{ #category : #examples }
JcCoreModelExamples >> emptyBuildsSurviveFailedRefresh [
	<gtExample>
	| client job requests cached |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			requests = 1 ifFalse: [ self error: 'Fixture request failed' ].
			'{"builds":[]}' ].
	job := JcCoreJob
			client: client
			names: #('empty')
			rawData: (Dictionary new
					at: 'name' put: 'empty';
					yourself).
	cached := job builds.
	self assert: cached isEmpty.
	self assert: job builds == cached.
	[ job refreshBuilds ]
		on: Error
		do: [ :exception | self assert: exception messageText equals: 'Fixture request failed' ].
	self assert: job builds == cached.
	self assert: requests equals: 2.
	^ job
]

{ #category : #examples }
JcCoreModelExamples >> emptyFolderJobsStayCached [
	<gtExample>
	| client folder requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			'{"jobs":[]}' ].
	folder := JcCoreJob
			client: client
			names: #('empty')
			rawData: (Dictionary new
					at: 'name' put: 'empty';
					yourself).
	self assert: folder jobs isEmpty.
	self assert: folder jobs isEmpty.
	self assert: requests equals: 1.
	self assert: folder refreshJobs isEmpty.
	self assert: requests equals: 2.
	^ folder
]

{ #category : #'test cases' }
JcCoreModelExamples >> executedSuiteViews [
	<gtExample>
	<return: #JcCoreRun>
	| run stage runView stageView |
	run := self executedSuitesPerStage.
	stage := run stages detect: [ :each | each name = 'Test Mac' ].
	runView := run gtTestSuitesFor: GtPhlowView empty.
	self assert: runView title equals: 'Test suites'.
	self assert: (runView asElementDo: [ :each | each ]) notNil.
	stageView := stage gtTestSuitesFor: GtPhlowView empty.
	self assert: stageView title equals: 'Executed suites'.
	self assert: (stageView asElementDo: [ :each | each ]) notNil.
	^ run
]

{ #category : #'test cases' }
JcCoreModelExamples >> executedSuitesPerStage [
	<gtExample>
	<return: #JcCoreRun>
	| log run suites mac linux |
	log := OrderedCollection new.
	run := self reportRunLoggingTo: log.
	suites := run testSuites.
	self assert: suites size equals: 3.
	self assert: (suites collect: #class) asSet asArray equals: {JcCoreTestSuite}.
	self assert: suites first stageName equals: 'Test Mac'.
	self assert: suites first durationSeconds equals: 2.5.
	self assert: suites first nodeId equals: '9'.
	self assert: run testSuites == suites.
	self
		assert: (log select: [ :each | each includesSubstring: 'duration' ]) size
		equals: 1.
	mac := run stages detect: [ :each | each name = 'Test Mac' ].
	linux := run stages detect: [ :each | each name = 'Test Linux' ].
	self assert: mac testSuites size equals: 2.
	self assert: mac testDurationSeconds equals: 9.5.
	self assert: linux testSuites size equals: 1.
	self assert: linux testSuites first name equals: 'Pkg-Other'.
	self assert: linux testSuites first durationText isString.
	^ run
]

{ #category : #'test cases' }
JcCoreModelExamples >> executedSuitesWithoutReport [
	<gtExample>
	<return: #JcCoreRun>
	| run |
	run := self buildWithoutTestReport.
	self assert: run testSuites isEmpty.
	self assert: run testSuites isEmpty.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> folderCachesAreIndependent [
	<gtExample>
	| client firstFolder secondFolder requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			'{"jobs":[]}' ].
	firstFolder := JcCoreJob
			client: client
			names: #('first')
			rawData: (Dictionary new
					at: 'name' put: 'first';
					yourself).
	secondFolder := JcCoreJob
			client: client
			names: #('second')
			rawData: (Dictionary new
					at: 'name' put: 'second';
					yourself).
	firstFolder jobs.
	secondFolder jobs.
	firstFolder jobs.
	self assert: requests equals: 2.
	firstFolder refreshJobs.
	self assert: requests equals: 3.
	self assert: secondFolder jobs isEmpty.
	self assert: requests equals: 3.
	^ firstFolder
]

{ #category : #examples }
JcCoreModelExamples >> folderJobsCachedUntilRefresh [
	<gtExample>
	| client folder requests initial refreshed |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example'.
	client
		responseProvider: [ :url | 
			self
				assert: url asString
				equals: 'https://jenkins.example/job/folder/api/json?tree=jobs%5Bname,fullName,url%5D'.
			requests := requests + 1.
			requests = 1
				ifTrue: [ '{"jobs":[{"name":"before"}]}' ]
				ifFalse: [ '{"jobs":[{"name":"after"}]}' ] ].
	folder := JcCoreJob
			client: client
			names: #('folder')
			rawData: (Dictionary new
					at: 'name' put: 'folder';
					yourself).
	initial := folder jobs.
	self assert: folder jobs == initial.
	self assert: requests equals: 1.
	refreshed := folder refreshJobs.
	self assert: refreshed first name equals: 'after'.
	self assert: refreshed ~~ initial.
	self assert: folder jobs == refreshed.
	self assert: requests equals: 2.
	^ folder
]

{ #category : #examples }
JcCoreModelExamples >> folderWithJobsView [
	<gtExample>
	| client folder |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci'.
	client
		responseProvider: [ :url | 
			self
				assert: url asString
				equals: 'https://jenkins.example/ci/job/folder/api/json?tree=jobs%5Bname,fullName,url%5D'.
			'{"jobs":[{"name":"demo","fullName":"folder/demo","url":"https://jenkins.example/ci/job/folder/job/demo/"}]}' ].
	folder := JcCoreJob
			client: client
			names: #('folder')
			rawData: (Dictionary new
					at: 'name' put: 'folder';
					yourself).
	self assert: folder jobs first fullName equals: 'folder/demo'.
	^ folder
]

{ #category : #steps }
JcCoreModelExamples >> followingLongStepLogScripter [
	<gtExample>
	<return: #BlScripter>
	| client run stage step scripter editor requests lines |
	requests := 0.
	lines := [ :from :to | 
		String
			streamContents: [ :stream | 
				from
					to: to
					do: [ :each | 
						stream
							nextPutAll: 'line ' , each printString;
							lf ] ] ].
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			(url asString includesSubstring: 'wfapi/describe')
				ifTrue: [ '{"status":"IN_PROGRESS"}' ]
				ifFalse: [ requests := requests + 1.
					requests = 1
						ifTrue: [ lines value: 1 value: 200 ]
						ifFalse: [ requests < 6
								ifTrue: [ lines value: requests * 100 value: requests * 100 + 9 ]
								ifFalse: [ '' ] ] ] ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	stage := JcCoreStage
			run: run
			parent: nil
			rawData: Dictionary new.
	step := JcCoreStep
			stage: stage
			rawData: (Dictionary new
					at: 'id' put: '13';
					at: 'status' put: 'IN_PROGRESS';
					yourself).
	scripter := BlScripter new.
	scripter
		element: ((step gtLogFor: GtPhlowView empty) asElementDo: [ :each | each ]).
	scripter element size: 500 @ 300.
	scripter pulse.
	editor := scripter element withAllChildrenBreadthFirst
			detect: [ :each | each isKindOf: BrEditor ].
	self assert: editor computeVerticalScrollOffset equals: 0.
	step followLogIn: editor everyMilliseconds: 50.
	(Delay forMilliseconds: 700) wait.
	scripter pulse.
	scripter pulse.
	self assert: editor lineCount equals: 240.
	self assert: editor computeVerticalScrollOffset > 150.
	self assert: editor computeVerticalScrollOffset + 2 >= (editor lineCount - 16).
	step stopFollowingLogIn: editor.
	^ scripter
]

{ #category : #steps }
JcCoreModelExamples >> followingStepLog [
	<gtExample>
	<return: #BlScripter>
	| client run stage step scripter editor requests text process |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			(url asString includesSubstring: 'wfapi/describe')
				ifTrue: [ '{"status":"SUCCESS"}' ]
				ifFalse: [ requests := requests + 1.
					requests = 1
						ifTrue: [ 'one' , String lf ]
						ifFalse: [ requests = 2 ifTrue: [ 'two' , String lf ] ifFalse: [ '' ] ] ] ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	stage := JcCoreStage
			run: run
			parent: nil
			rawData: Dictionary new.
	step := JcCoreStep
			stage: stage
			rawData: (Dictionary new
					at: 'id' put: '13';
					at: 'status' put: 'IN_PROGRESS';
					yourself).
	editor := BrEditor new
			aptitude: BrGlamorousCodeEditorAptitude;
			text: step logText asRopedText;
			constraintsDo: [ :c | 
				c horizontal matchParent.
				c vertical matchParent ].
	scripter := BlScripter new.
	scripter element: editor.
	text := editor text.
	step followLogIn: editor everyMilliseconds: 50.
	process := editor userData at: #jenkinsLogFollower.
	step followLogIn: editor everyMilliseconds: 50.
	self assert: (editor userData at: #jenkinsLogFollower) == process.
	self assert: (step isFollowingLogIn: editor).
	(Delay forMilliseconds: 600) wait.
	scripter pulse.
	self assert: step logText equals: 'one' , String lf , 'two' , String lf.
	self assert: editor text == text.
	self assert: editor text asString equals: 'one' , String lf , 'two' , String lf.
	step stopFollowingLogIn: editor.
	self assert: (step isFollowingLogIn: editor) not.
	^ scripter
]

{ #category : #examples }
JcCoreModelExamples >> imageArtifact [
	<gtExample>
	| client run artifact bytes |
	bytes := ZnBase64Encoder new
			decode: 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client responseProvider: [ :url | bytes ].
	run := JcCoreRun
			client: client
			jobNames: #('demo')
			rawData: (Dictionary new
					at: 'number' put: 8;
					yourself).
	artifact := JcCoreArtifact
			run: run
			rawData: (Dictionary new
					at: 'fileName' put: 'figure.png';
					at: 'relativePath' put: 'figure.png';
					yourself).
	self assert: artifact isImage.
	self assert: artifact data equals: bytes.
	^ artifact
]

{ #category : #examples }
JcCoreModelExamples >> jobWithBuildsView [
	<gtExample>
	| client job |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci'.
	client
		responseProvider: [ :url | 
			self
				assert: url asString
				equals: 'https://jenkins.example/ci/job/demo/api/json?tree=builds%5Bnumber,url,result,building,duration,timestamp%5D'.
			'{"builds":[{"number":7,"url":"https://jenkins.example/ci/job/demo/7/"}]}' ].
	job := JcCoreJob
			client: client
			names: #('demo')
			rawData: (Dictionary new
					at: 'name' put: 'demo';
					yourself).
	self assert: job builds first number equals: 7.
	^ job
]

{ #category : #examples }
JcCoreModelExamples >> legacyStagesHaveNoEdges [
	<gtExample>
	<return: #JcCoreRun>
	| run |
	run := self buildWithLegacyStages.
	self assert: run hasStageTree not.
	self assert: run stageEdges isEmpty.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> missingArtifactContents [
	<gtExample>
	| client run artifact requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			(ZnHttpUnsuccessful response: (ZnResponse notFound: url)) signal ].
	run := JcCoreRun
			client: client
			jobNames: #('demo')
			rawData: (Dictionary new
					at: 'number' put: 8;
					yourself).
	artifact := JcCoreArtifact
			run: run
			rawData: (Dictionary new
					at: 'fileName' put: 'missing.txt';
					at: 'relativePath' put: 'missing.txt';
					yourself).
	self assert: artifact data isNil.
	self assert: artifact data isNil.
	self assert: requests equals: 1.
	^ artifact
]

{ #category : #examples }
JcCoreModelExamples >> nestedFolderJobs [
	<gtExample>
	| client folder branch |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci'.
	client
		responseProvider: [ :url | 
			url asString
				= 'https://jenkins.example/ci/api/json?tree=jobs%5Bname,fullName,url%5D'
				ifTrue: [ '{"jobs":[{"name":"folder","fullName":"folder","url":"https://jenkins.example/ci/job/folder/"}]}' ]
				ifFalse: [ self
						assert: url asString
						equals: 'https://jenkins.example/ci/job/folder/api/json?tree=jobs%5Bname,fullName,url%5D'.
					'{"jobs":[{"name":"feature/x","fullName":"folder/feature/x","url":"https://jenkins.example/ci/job/folder/job/feature%2Fx/"}]}' ] ].
	folder := client jobs first.
	branch := folder jobs first.
	self assert: folder name equals: 'folder'.
	self assert: branch names equals: #('folder' 'feature/x').
	self assert: branch fullName equals: 'folder/feature/x'.
	^ branch
]

{ #category : #examples }
JcCoreModelExamples >> parallelStageEdges [
	<gtExample>
	<return: #JcCoreRun>
	| run names |
	run := self buildWithParallelStages.
	names := run stageEdges
			collect: [ :edge | edge key name , '->' , edge value name ].
	self
		assert: names asSet
		equals: #('Build->Parallel' 'Parallel->Linux' 'Parallel->Mac' 'Linux->Test Linux' 'Test Linux->Deploy' 'Mac->Deploy')
				asSet.
	self assert: names size equals: 6.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> pharoDebugLogArtifact [
	<gtExample>
	| client run artifact |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client responseProvider: [ :url | '' ].
	run := JcCoreRun
			client: client
			jobNames: #('demo')
			rawData: (Dictionary new
					at: 'number' put: 8;
					yourself).
	artifact := JcCoreArtifact
			run: run
			rawData: (Dictionary new
					at: 'fileName' put: 'PharoDebug.log';
					at: 'relativePath' put: 'PharoDebug.log';
					yourself).
	self assert: artifact isPharoDebugLog.
	^ artifact
]

{ #category : #builds }
JcCoreModelExamples >> queueUnavailable [
	<gtExample>
	<return: #JcCoreJob>
	| client job |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example'.
	client
		responseProvider: [ :url | 
			(url asString includesSubstring: '/queue/api/json')
				ifTrue: [ (ZnHttpUnsuccessful response: (ZnResponse notFound: url)) signal ]
				ifFalse: [ '{"builds":[]}' ] ].
	job := JcCoreJob
			client: client
			names: #('demo')
			rawData: (Dictionary new
					at: 'name' put: 'demo';
					at: 'url' put: 'https://jenkins.example/job/demo/';
					yourself).
	self assert: job queuedRuns isEmpty.
	^ job
]

{ #category : #builds }
JcCoreModelExamples >> queuedRunInBuildsView [
	<gtExample>
	<return: #JcCoreJob>
	| client job queued view |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example'.
	client
		responseProvider: [ :url | 
			(url asString includesSubstring: '/queue/api/json')
				ifTrue: [ '{"items":[{"id":1,"inQueueSince":1730000000000,"why":"Build #8 is already in progress","task":{"url":"https://jenkins.example/job/demo/"}},{"id":2,"inQueueSince":1730000000000,"why":"other","task":{"url":"https://jenkins.example/job/other/"}}]}' ]
				ifFalse: [ '{"builds":[{"number":8,"url":"https://jenkins.example/job/demo/8/","building":true}]}' ] ].
	job := JcCoreJob
			client: client
			names: #('demo')
			rawData: (Dictionary new
					at: 'name' put: 'demo';
					at: 'url' put: 'https://jenkins.example/job/demo/';
					yourself).
	self assert: job builds size equals: 1.
	queued := job queuedRuns.
	self assert: queued size equals: 1.
	self assert: queued first isQueued.
	self assert: queued first number equals: 9.
	self assert: queued first resultText equals: 'QUEUED'.
	self
		assert: queued first queuedReason
		equals: 'Build #8 is already in progress'.
	self assert: queued first durationText isEmpty not.
	self assert: queued first startTimeText isEmpty not.
	self
		assert: queued first resultBackgroundColor
		equals: BrGlamorousColors lightBorderColor.
	self assert: queued first stages isEmpty.
	self assert: queued first artifacts isEmpty.
	self assert: queued first problematicTests isEmpty.
	self assert: job queuedRuns == queued.
	view := job gtBuildsFor: GtPhlowView empty.
	self assert: (view asElementDo: [ :each | each ]) notNil.
	^ job
]

{ #category : #examples }
JcCoreModelExamples >> reinitializeJobClearsBuilds [
	<gtExample>
	| client job requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			requests = 1
				ifTrue: [ self assert: (url pathSegments includes: 'first') ]
				ifFalse: [ self assert: (url pathSegments includes: 'second') ].
			'{"builds":[]}' ].
	job := JcCoreJob
			client: client
			names: #('first')
			rawData: (Dictionary new
					at: 'name' put: 'first';
					yourself).
	self assert: job builds isEmpty.
	job
		client: client
		names: #('second')
		rawData: (Dictionary new
				at: 'name' put: 'second';
				yourself).
	self assert: job builds isEmpty.
	self assert: requests equals: 2.
	^ job
]

{ #category : #examples }
JcCoreModelExamples >> releaseCommitsFromArtifact [
	<gtExample>
	<return: #JcCoreRun>
	| client run requests commits first diffView |
	requests := OrderedCollection new.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests add: url asString.
			(url asString includesSubstring: 'tree=artifacts')
				ifTrue: [ '{"artifacts":[{"fileName":"newcommits.json","relativePath":"gt-releaser/newcommits.json"}]}' ]
				ifFalse: [ self
						assert: (url asString endsWith: '/7/artifact/gt-releaser/newcommits.json').
					'{"version":1,"commits":[{"repository":"feenkcom/beacon-st","repositoryUrl":"https://github.com/feenkcom/beacon-st","id":"265f3d0000000000000000000000000000000000","url":"https://github.com/feenkcom/beacon-st/commit/265f3d0000000000000000000000000000000000","author":"Jane Doe","date":"2026-11-30T11:56:18-03:00","message":"Update repository URL\nMore details","files":[{"path":"src/A.st","editType":"edit","patch":"@@ -1 +1 @@\n-old\n+new"},{"path":"logo.png","editType":"add"},{"path":"big.st","editType":"edit","patch":"@@ -0,0 +1 @@\n+x","patchTruncated":true}]},{"repository":"feenkcom/Bloc","repositoryUrl":"https://github.com/feenkcom/Bloc","id":"2d26f80000000000000000000000000000000000","url":"https://github.com/feenkcom/Bloc/commit/2d26f80000000000000000000000000000000000","author":"John Roe","date":"2026-11-30T10:00:00+01:00","message":"migrate beacon","files":[]}]}' ] ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					at: 'building' put: false;
					yourself).
	commits := run releaseCommits.
	self assert: commits size equals: 2.
	self
		assert: (commits collect: #class) asSet asArray
		equals: {JcCoreReleaseCommit}.
	self assert: run releaseCommits == commits.
	self assert: requests size equals: 2.
	first := commits first.
	self assert: first shortId equals: '265f3d00'.
	self assert: first repositoryName equals: 'feenkcom/beacon-st'.
	self assert: first summary equals: 'Update repository URL'.
	self
		assert: first message lines
		equals: #('Update repository URL' 'More details').
	self assert: first authorName equals: 'Jane Doe'.
	self assert: first timestamp asDate equals: '2026-11-30' asDate.
	self
		assert: first webUrl
		equals: 'https://github.com/feenkcom/beacon-st/commit/265f3d0000000000000000000000000000000000'.
	self assert: commits last repositoryName equals: 'feenkcom/Bloc'.
	self assert: first files size equals: 3.
	self assert: first files first class equals: JcCoreCommitFile.
	self assert: first files first gtDisplayString equals: 'edit src/A.st'.
	self
		assert: first files first patch
		equals: '@@ -1 +1 @@' , String lf , '-old' , String lf , '+new'.
	self assert: (first files at: 2) patch isNil.
	self assert: ((first files at: 3) patch endsWith: 'truncated').
	self assert: requests size equals: 2.
	diffView := first files first gtDiffFor: GtPhlowEmptyView new.
	self assert: diffView class equals: GtPhlowTextEditorView.
	self
		assert: (run gtReleaseCommitsFor: GtPhlowEmptyView new) class
		equals: GtPhlowColumnedListView.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> releaseCommitsWithoutArtifact [
	<gtExample>
	<return: #JcCoreRun>
	| client run requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			'{"artifacts":[{"fileName":"a.log","relativePath":"logs/a.log"}]}' ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	self assert: run releaseCommits isEmpty.
	self assert: run releaseCommits isEmpty.
	self assert: requests equals: 1.
	self assert: run releaseCommitsArtifact isNil.
	^ run
]

{ #category : #support }
JcCoreModelExamples >> reportRunLoggingTo: aLog [
	| client |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			| text tree |
			text := url asString.
			aLog add: text.
			tree := url queryAt: 'tree' ifAbsent: [ '' ].
			(text includesSubstring: '/stages/tree')
				ifTrue: [ '{"status":"ok","data":{"complete":true,"stages":[{"id":"2","name":"Parallel","type":"PARALLEL_BLOCK","state":"success","children":[{"id":"3","name":"Agent (arm-x)","type":"PARALLEL","state":"failed","children":[{"id":"4","name":"Test Mac","state":"failed","children":[]}]},{"id":"5","name":"Agent (lin-x)","type":"PARALLEL","state":"success","children":[{"id":"6","name":"Test Linux","state":"success","children":[]}]}]}]}}' ]
				ifFalse: [ (text includesSubstring: '/testReport/')
						ifTrue: [ (tree includesSubstring: 'duration') ifTrue: [ '{"suites":[{"name":"Pkg-DemoExamples","nodeId":"9","enclosingBlockNames":["Test Mac","Agent (arm-x)"],"duration":2.5},{"name":"Pkg-Other","nodeId":"10","enclosingBlockNames":["Test Linux","Agent (lin-x)"],"duration":10.0},{"name":"Pkg-Slow","nodeId":"11","enclosingBlockNames":["Test Mac","Agent (arm-x)"],"duration":7.0}]}' ] ifFalse: [ (tree includesSubstring: 'errorDetails')
								ifTrue: [ (tree endsWith: '{0,1}')
										ifTrue: [ '{"suites":[{"cases":[{"className":"Pkg.Examples.DemoExamples","name":"passes","status":"PASSED","errorDetails":null,"errorStackTrace":null,"skippedMessage":null},{"className":"Pkg.Examples.DemoExamples","name":"fails","status":"FAILED","errorDetails":"boom","errorStackTrace":"DemoExamples>>fails","skippedMessage":null},{"className":"Pkg.Examples.DemoExamples","name":"skips","status":"SKIPPED","errorDetails":null,"errorStackTrace":null,"skippedMessage":"not now"}]}]}' ]
										ifFalse: [ '{"suites":[{"cases":[{"className":"Pkg.Examples.DemoExamples","name":"fails","status":"FAILED","errorDetails":"boom on linux","errorStackTrace":"stack","skippedMessage":null}]}]}' ] ]
								ifFalse: [ '{"suites":[{"name":"Pkg-DemoExamples","nodeId":"9","enclosingBlockNames":["Test Mac","Agent (arm-x)"],"cases":[{"className":"Pkg.Examples.DemoExamples","name":"passes","status":"PASSED"},{"className":"Pkg.Examples.DemoExamples","name":"fails","status":"FAILED"},{"className":"Pkg.Examples.DemoExamples","name":"skips","status":"SKIPPED"}]},{"name":"Pkg-DemoExamples","nodeId":"10","enclosingBlockNames":["Test Linux","Agent (lin-x)"],"cases":[{"className":"Pkg.Examples.DemoExamples","name":"fails","status":"FAILED"}]}]}' ] ] ]
						ifFalse: [ '{"artifacts":[{"fileName":"step.png","relativePath":"artifacts/arm-x/gt-examples/pharo-local/scripter/DemoExamples/fails/step.png"},{"fileName":"step-events-all.txt","relativePath":"artifacts/arm-x/gt-examples/pharo-local/scripter/DemoExamples/fails/step-events-all.txt"},{"fileName":"step.png","relativePath":"artifacts/lin-x/gt-examples/pharo-local/scripter/DemoExamples/fails/step.png"},{"fileName":"step.png","relativePath":"artifacts/arm-x/gt-examples/pharo-local/scripter/OtherExamples/other/step.png"},{"fileName":"PharoDebug.log","relativePath":"artifacts/arm-x/gt-examples/PharoDebug.log"}]}' ] ] ].
	^ JcCoreRun
		client: client
		jobNames: #('main')
		rawData: (Dictionary new
				at: 'number' put: 7;
				at: 'building' put: false;
				yourself)
]

{ #category : #examples }
JcCoreModelExamples >> runCommits [
	<gtExample>
	<return: #JcCoreRun>
	| client run requests commit |
	requests := OrderedCollection new.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests add: url asString.
			'{"actions":[{},{"remoteUrls":["git@github.com:feenkcom/other.git"],"lastBuiltRevision":{"SHA1":"0000"}},{"remoteUrls":["git@github.com:feenkcom/gtoolkit.git"],"lastBuiltRevision":{"SHA1":"9f18566a1a36e1464a9afed8b5a10a12fd956f78"}}],"changeSets":[{"kind":"git","items":[{"commitId":"9f18566a1a36e1464a9afed8b5a10a12fd956f78","msg":"Fix link\nMore details","author":{"fullName":"Jane Doe"},"timestamp":1796050578000,"paths":[{"editType":"edit","file":"a.lepiter"}]}]}]}' ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					at: 'building' put: false;
					yourself).
	self assert: run commits size equals: 1.
	self assert: run commits == run commits.
	self assert: requests size equals: 1.
	self assert: (requests first includesSubstring: 'changeSets').
	commit := run commits first.
	self assert: commit shortId equals: '9f18566a'.
	self assert: commit summary equals: 'Fix link'.
	self assert: commit message lines equals: #('Fix link' 'More details').
	self assert: commit authorName equals: 'Jane Doe'.
	self assert: commit repositoryName equals: 'feenkcom/gtoolkit'.
	self assert: commit timestamp asUnixTime equals: 1796050578.
	self assert: commit paths size equals: 1.
	self
		assert: commit webUrl
		equals: 'https://github.com/feenkcom/gtoolkit/commit/9f18566a1a36e1464a9afed8b5a10a12fd956f78'.
	self assert: commit gtDisplayString equals: '9f18566a Fix link'.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> runWithoutCommits [
	<gtExample>
	<return: #JcCoreRun>
	| client run |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client responseProvider: [ :url | '{"changeSets":[]}' ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	self assert: run commits isEmpty.
	client
		responseProvider: [ :url | (ZnHttpUnsuccessful response: (ZnResponse notFound: url)) signal ].
	run refreshCommits.
	self assert: run commits isEmpty.
	^ run
]

{ #category : #builds }
JcCoreModelExamples >> runningBuildDurationSinceStart [
	<gtExample>
	<return: #JcCoreRun>
	| run started |
	started := DateAndTime now asUnixTime - 125.
	run := JcCoreRun
			client: JcCoreClient new
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					at: 'building' put: true;
					at: 'timestamp' put: started * 1000;
					yourself).
	self assert: run startTime asUnixTime equals: started.
	self assert: (DateAndTime now - run startTime) asSeconds < 200.
	self assert: (run durationText beginsWith: '2 minutes').
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> runningBuildForViews [
	<gtExample>
	| client run |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci'.
	client
		responseProvider: [ :url | 
			self
				assert: url asString
				equals: 'https://jenkins.example/ci/job/demo/8/api/json?tree=number,result,timestamp,duration,url,building'.
			'{"number":8,"building":true,"result":null,"timestamp":1730000001000,"duration":0}' ].
	run := JcCoreRun
			client: client
			jobNames: #('demo')
			rawData: (Dictionary new
					at: 'number' put: 8;
					at: 'url' put: 'https://jenkins.example/ci/job/demo/8/';
					yourself).
	self assert: run rawData size equals: 2.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> runningBuildLoadsDetailsOnce [
	<gtExample>
	| client job run requestCount |
	requestCount := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci/'.
	client
		responseProvider: [ :url | 
			requestCount := requestCount + 1.
			requestCount = 1
				ifTrue: [ self
						assert: url asString
						equals: 'https://jenkins.example/ci/job/folder/job/feature%2Fx/api/json?tree=builds%5Bnumber,url,result,building,duration,timestamp%5D'.
					'{"builds":[{"number":42,"url":"https://jenkins.example/ci/job/folder/job/feature%2Fx/42/"}]}' ]
				ifFalse: [ self
						assert: url asString
						equals: 'https://jenkins.example/ci/job/folder/job/feature%2Fx/42/api/json?tree=number,result,timestamp,duration,url,building'.
					'{"number":42,"building":true,"result":null,"timestamp":1730000000000}' ] ].
	job := JcCoreJob
			client: client
			names: #('folder' 'feature/x')
			rawData: (Dictionary new
					at: 'name' put: 'feature/x';
					yourself).
	run := job builds first.
	self assert: run number equals: 42.
	self assert: run building.
	self assert: run result equals: nil.
	self assert: run duration equals: nil.
	self assert: run timestamp equals: 1730000000000.
	self assert: requestCount equals: 2.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> runningBuildWithoutTestReport [
	<gtExample>
	| client run requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			self error: 'Unexpected request' ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					at: 'building' put: true;
					yourself).
	self assert: run problematicTests isEmpty.
	self assert: requests equals: 0.
	^ run
]

{ #category : #builds }
JcCoreModelExamples >> runningColors [
	<gtExample>
	<return: #JcCoreRun>
	| run running stage step |
	run := self runningBuildDurationSinceStart.
	running := BrGlamorousColors primaryBorderColor.
	self assert: run resultBackgroundColor equals: running.
	stage := JcCoreStage
			run: run
			parent: nil
			rawData: (Dictionary new
					at: 'name' put: 'Test';
					at: 'state' put: 'running';
					yourself).
	self assert: stage resultBackgroundColor equals: running.
	self
		assert: (JcCoreStage backgroundColorForStatus: 'IN_PROGRESS')
		equals: running.
	self
		assert: (JcCoreStage backgroundColorForStatus: 'SUCCESS')
		equals: BrGlamorousColors successBackgroundColor.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> runningStageTree [
	<gtExample>
	| client run |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | '{"status":"ok","data":{"complete":false,"stages":[{"id":"1","name":"Build","state":"running","totalDurationMillis":-1,"children":[]}]}}' ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					at: 'building' put: true;
					yourself).
	self assert: run stages first status equals: 'RUNNING'.
	self assert: run stages first durationText isString.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> sequentialStageEdges [
	<gtExample>
	<return: #JcCoreRun>
	| run |
	run := self buildWithStages.
	self assert: run hasStageTree.
	self assert: run stageEdges size equals: 1.
	self assert: run stageEdges first key name equals: 'Build'.
	self assert: run stageEdges first value name equals: 'Test'.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> stageCardScripter [
	<gtExample>
	<return: #BlScripter>
	| scripter stage elements labels |
	stage := self buildWithStages stages last.
	scripter := BlScripter new.
	scripter element: stage cardElement.
	elements := scripter element withAllChildrenBreadthFirst.
	labels := elements select: [ :each | each isKindOf: BrLabel ].
	self assert: (labels anySatisfy: [ :each | each text asString = 'Test' ]).
	self
		assert: (labels anySatisfy: [ :each | each text asString = stage durationText ]).
	self
		assert: (elements
				anySatisfy: [ :each | each background paint color = stage resultBackgroundColor ]).
	^ scripter
]

{ #category : #examples }
JcCoreModelExamples >> stageStatusIconScripter [
	<gtExample>
	<return: #BlScripter>
	| scripter stage |
	stage := self buildWithStages stages last.
	scripter := BlScripter new.
	scripter element: stage statusIcon.
	self
		assert: scripter element background paint color
		equals: stage resultBackgroundColor.
	self assert: scripter element geometry class equals: BlCircleGeometry.
	^ scripter
]

{ #category : #examples }
JcCoreModelExamples >> stageTestCasesAndArtifacts [
	<gtExample>
	<return: #JcCoreRun>
	| run mac linux agent |
	run := self reportRunLoggingTo: OrderedCollection new.
	mac := run stages detect: [ :each | each name = 'Test Mac' ].
	linux := run stages detect: [ :each | each name = 'Test Linux' ].
	agent := run stages detect: [ :each | each name = 'Agent (arm-x)' ].
	self assert: mac testCases size equals: 2.
	self assert: linux testCases size equals: 1.
	self assert: agent testCases size equals: 2.
	self
		assert: (run stages detect: [ :each | each name = 'Parallel' ]) testCases isEmpty.
	self assert: mac agentTarget equals: 'arm-x'.
	self
		assert: (mac artifacts collect: #name) asArray
		equals: #('step.png' 'step-events-all.txt' 'step.png' 'PharoDebug.log').
	self assert: (run stageForTestCase: run problematicTests third) == linux.
	self
		assert: (run stages detect: [ :each | each name = 'Parallel' ]) artifacts isEmpty.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> stageViews [
	<gtExample>
	<return: #JcCoreStage>
	| stage stepsView childrenView logView |
	stage := self stageWithSteps.
	stepsView := stage gtStepsFor: GtPhlowView empty.
	self assert: stepsView title equals: 'Steps'.
	self assert: (stepsView asElementDo: [ :each | each ]) notNil.
	childrenView := self buildWithParallelStages rootStages second
			gtChildrenFor: GtPhlowView empty.
	self assert: (childrenView asElementDo: [ :each | each ]) notNil.
	logView := self stepWithLog gtLogFor: GtPhlowView empty.
	self assert: (logView asElementDo: [ :each | each ]) notNil.
	self
		assert: (self stepWithoutLog gtLogFor: GtPhlowView empty) title
		equals: 'Log'.
	^ stage
]

{ #category : #examples }
JcCoreModelExamples >> stageWithSteps [
	<gtExample>
	<return: #JcCoreStage>
	| client run stage requests steps |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			self
				assert: url asString
				equals: 'https://jenkins.example/ci/job/folder/job/main/7/execution/node/12/wfapi/describe'.
			'{"id":"12","name":"Test","stageFlowNodes":[{"id":"13","name":"Shell Script","status":"SUCCESS","parameterDescription":"echo ok","durationMillis":1500},{"id":"14","name":"Shell Script","status":"FAILED","parameterDescription":null,"durationMillis":-1}]}' ].
	run := JcCoreRun
			client: client
			jobNames: #('folder' 'main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	stage := JcCoreStage
			run: run
			parent: nil
			rawData: (Dictionary new
					at: 'id' put: '12';
					at: 'name' put: 'Test';
					yourself).
	steps := stage steps.
	self assert: steps size equals: 2.
	self assert: steps first class equals: JcCoreStep.
	self assert: steps first gtDisplayString equals: 'Shell Script - echo ok'.
	self assert: steps first status equals: 'SUCCESS'.
	self assert: steps first durationText isEmpty not.
	self assert: steps second gtDisplayString equals: 'Shell Script'.
	self assert: steps second parameterDescription equals: ''.
	self
		assert: steps second resultBackgroundColor
		equals: BrGlamorousColors errorBackgroundColor.
	self assert: stage steps == steps.
	self assert: requests equals: 1.
	^ stage
]

{ #category : #examples }
JcCoreModelExamples >> stageWithoutStepData [
	<gtExample>
	<return: #JcCoreStage>
	| client run stage requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			(ZnHttpUnsuccessful response: (ZnResponse notFound: url)) signal ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	stage := JcCoreStage
			run: run
			parent: nil
			rawData: (Dictionary new
					at: 'id' put: '3';
					at: 'name' put: 'Parallel';
					yourself).
	self assert: stage steps isEmpty.
	self assert: stage steps isEmpty.
	self assert: requests equals: 1.
	^ stage
]

{ #category : #examples }
JcCoreModelExamples >> stagesMapView [
	<gtExample>
	<return: #JcCoreRun>
	| run view element cards |
	run := self buildWithParallelStages.
	view := run gtStagesMapFor: GtPhlowView empty.
	self assert: view title equals: 'Stages map'.
	element := view asElementDo: [ :each | each ].
	cards := element withAllChildrenBreadthFirst
			select: [ :each | each isKindOf: BrHorizontalPane ].
	self assert: cards size equals: run stages size.
	^ run
]

{ #category : #steps }
JcCoreModelExamples >> stepStatusRefreshed [
	<gtExample>
	<return: #JcCoreStep>
	| client run stage step |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			self assert: (url asString endsWith: '/execution/node/13/wfapi/describe').
			'{"id":"13","status":"SUCCESS"}' ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	stage := JcCoreStage
			run: run
			parent: nil
			rawData: Dictionary new.
	step := JcCoreStep
			stage: stage
			rawData: (Dictionary new
					at: 'id' put: '13';
					at: 'status' put: 'IN_PROGRESS';
					yourself).
	self assert: step isInProgress.
	self assert: step refreshStatus equals: 'SUCCESS'.
	self assert: step isInProgress not.
	self assert: (step gtLogFor: GtPhlowView empty) title equals: 'Log'.
	^ step
]

{ #category : #steps }
JcCoreModelExamples >> stepWithLog [
	<gtExample>
	<return: #JcCoreStep>
	| client run stage step urls |
	urls := OrderedCollection new.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			urls add: url asString.
			(url queryAt: 'start') = '0'
				ifTrue: [ '[Pipeline] sh' , String lf , '+ echo <ok> & done' , String lf ]
				ifFalse: [ (url queryAt: 'start') = '33' ifTrue: [ 'ok' , String lf ] ifFalse: [ '' ] ] ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	stage := JcCoreStage
			run: run
			parent: nil
			rawData: Dictionary new.
	step := JcCoreStep
			stage: stage
			rawData: (Dictionary new
					at: 'id' put: '13';
					at: 'name' put: 'Shell Script';
					yourself).
	self
		assert: step logText
		equals: '[Pipeline] sh' , String lf , '+ echo <ok> & done' , String lf.
	self assert: step logText == step logText.
	self assert: urls size equals: 1.
	self
		assert: urls first
		equals: 'https://jenkins.example/job/main/7/execution/node/13/log/logText/progressiveText?start=0'.
	self assert: step appendLog.
	self
		assert: step logText
		equals: '[Pipeline] sh' , String lf , '+ echo <ok> & done' , String lf , 'ok'
				, String lf.
	self assert: step appendLog not.
	self assert: (urls last endsWith: 'start=36').
	^ step
]

{ #category : #examples }
JcCoreModelExamples >> stepWithoutLog [
	<gtExample>
	<return: #JcCoreStep>
	| client run stage step requests |
	requests := 0.
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/'.
	client
		responseProvider: [ :url | 
			requests := requests + 1.
			(ZnHttpUnsuccessful response: (ZnResponse notFound: url)) signal ].
	run := JcCoreRun
			client: client
			jobNames: #('main')
			rawData: (Dictionary new
					at: 'number' put: 7;
					yourself).
	stage := JcCoreStage
			run: run
			parent: nil
			rawData: Dictionary new.
	step := JcCoreStep
			stage: stage
			rawData: (Dictionary new
					at: 'id' put: '13';
					yourself).
	self assert: step logText equals: ''.
	self assert: step logText equals: ''.
	self assert: requests equals: 1.
	^ step
]

{ #category : #examples }
JcCoreModelExamples >> testCaseDetailsLoadedLazily [
	<gtExample>
	<return: #JcCoreRun>
	| log run cases |
	log := OrderedCollection new.
	run := self reportRunLoggingTo: log.
	cases := run problematicTests.
	self assert: log size equals: 1.
	self assert: cases first errorDetails equals: 'boom'.
	self assert: cases first errorStackTrace equals: 'DemoExamples>>fails'.
	self assert: cases second skippedMessage equals: 'not now'.
	self assert: cases second errorDetails equals: ''.
	self assert: log size equals: 2.
	self assert: cases third errorDetails equals: 'boom on linux'.
	self assert: cases third errorDetails equals: 'boom on linux'.
	self assert: log size equals: 3.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> testCaseScripterArtifacts [
	<gtExample>
	<return: #JcCoreRun>
	| run cases |
	run := self reportRunLoggingTo: OrderedCollection new.
	cases := run problematicTests.
	self
		assert: (cases first scripterArtifacts collect: #name) asArray
		equals: #('step.png' 'step-events-all.txt').
	self
		assert: (cases first scripterArtifacts
				allSatisfy: [ :each | each platformName = 'arm-x' ]).
	self assert: cases second scripterArtifacts isEmpty.
	self assert: cases third scripterArtifacts size equals: 1.
	self assert: cases third scripterArtifacts first platformName equals: 'lin-x'.
	self assert: run scripterArtifacts size equals: 4.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> testCaseStatusIconScripter [
	<gtExample>
	<return: #BlScripter>
	| scripter case |
	case := self buildWithTestCases problematicTests second.
	scripter := BlScripter new.
	scripter element: case statusIcon.
	self
		assert: scripter element background paint color
		equals: BrGlamorousColors failureBackgroundColor.
	self
		assert: case resultBackgroundColor
		equals: BrGlamorousColors failureBackgroundColor.
	^ scripter
]

{ #category : #'test cases' }
JcCoreModelExamples >> testCaseStep [
	<gtExample>
	<return: #JcCoreRun>
	| run client previous case step other |
	run := self reportRunLoggingTo: OrderedCollection new.
	client := run client.
	previous := client instVarNamed: 'responseProvider'.
	client
		responseProvider: [ :url | 
			| text |
			text := url asString.
			(text includesSubstring: '/execution/node/4/wfapi/describe')
				ifTrue: [ '{"id":"4","name":"Test Mac","stageFlowNodes":[{"id":"8","name":"Checkout","status":"SUCCESS"},{"id":"9","name":"Shell Script","status":"FAILED","parameterDescription":"run tests"}]}' ]
				ifFalse: [ (text includesSubstring: '/execution/node/9/log/logText/progressiveText')
						ifTrue: [ 'boom log' ]
						ifFalse: [ previous value: url ] ] ].
	case := run problematicTests first.
	step := case step.
	self assert: step class equals: JcCoreStep.
	self assert: step id equals: '9'.
	self assert: case stage name equals: 'Test Mac'.
	self assert: step logText equals: 'boom log'.
	other := run problematicTests third.
	self assert: other step isNil.
	self
		assert: (case gtConsoleLogFor: GtPhlowView empty) title
		equals: 'Console log'.
	self
		assert: ((case gtConsoleLogFor: GtPhlowView empty) asElementDo: [ :each | each ]) notNil.
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> testCaseViews [
	<gtExample>
	<return: #JcCoreRun>
	| run case stage |
	run := self reportRunLoggingTo: OrderedCollection new.
	case := run problematicTests first.
	stage := run stages detect: [ :each | each name = 'Test Mac' ].
	{run gtProblematicTestsFor: GtPhlowView empty.
		run gtScripterArtifactsFor: GtPhlowView empty.
		stage gtProblematicTestsFor: GtPhlowView empty.
		stage gtArtifactsFor: GtPhlowView empty.
		case gtErrorDetailsFor: GtPhlowView empty.
		case gtTestFor: GtPhlowView empty.
		case gtArtifactsFor: GtPhlowView empty.
		case gtScreenshotsFor: GtPhlowView empty}
		do: [ :view | self assert: (view asElementDo: [ :each | each ]) notNil ].
	^ run
]

{ #category : #examples }
JcCoreModelExamples >> testCaseWithoutReport [
	<gtExample>
	<return: #JcCoreRun>
	| run |
	run := self buildWithoutTestReport.
	self assert: run problematicTests isEmpty.
	self
		assert: (JcCoreStage
				run: run
				parent: nil
				rawData: (Dictionary new
						at: 'name' put: 'Test';
						yourself)) testCases isEmpty.
	^ run
]

{ #category : #urls }
JcCoreModelExamples >> webUrlsOfModelObjects [
	<gtExample>
	<return: #JcCoreRun>
	| run runUrl stage case suite artifact step |
	run := self reportRunLoggingTo: OrderedCollection new.
	runUrl := 'https://jenkins.example/job/main/7/'.
	self assert: run webUrl equals: runUrl.
	self assert: run client webUrl equals: 'https://jenkins.example/'.
	stage := run stages detect: [ :each | each name = 'Test Mac' ].
	self assert: stage webUrl equals: runUrl , 'execution/node/4/'.
	case := run problematicTests first.
	self
		assert: case webUrl
		equals: runUrl , 'testReport/Pkg.Examples/DemoExamples/fails/'.
	self assert: run testSuites first webUrl equals: runUrl , 'execution/node/9/'.
	artifact := run artifacts first.
	self assert: artifact webUrl equals: artifact url.
	step := JcCoreStep
			stage: stage
			rawData: (Dictionary new
					at: 'id' put: '13';
					yourself).
	self assert: step webUrl equals: runUrl , 'execution/node/13/log/'.
	{run.
		stage.
		case.
		step.
		artifact}
		do: [ :each | 
			| view |
			view := each gtWebUrlFor: GtPhlowView empty.
			self assert: view title equals: 'URL'.
			self assert: (view asElementDo: [ :element | element ]) notNil ].
	^ run
]
