"
Offline examples for {{gtClass:JcCoreArtifactTree}} and {{gtClass:JcCoreArtifactTreeNode}}, including the {{gtMethod:JcCoreRun>>#gtArtifactsFor:}} view.
"
Class {
	#name : #JcCoreArtifactTreeExamples,
	#superclass : #Object,
	#category : #'GToolkit-Jenkins-CoreAPI-Examples'
}

{ #category : #examples }
JcCoreArtifactTreeExamples >> artifactsView [
	<gtExample>
	| view |
	view := self runWithNestedArtifacts gtArtifactsFor: GtPhlowView empty.
	self assert: view class equals: GtPhlowColumnedTreeView.
	^ view
]

{ #category : #examples }
JcCoreArtifactTreeExamples >> emptyTree [
	<gtExample>
	| tree |
	tree := JcCoreArtifactTree artifacts: #().
	self assert: tree roots isEmpty.
	^ tree
]

{ #category : #examples }
JcCoreArtifactTreeExamples >> nonStonInspectionActions [
	<gtExample>
	| artifact tree fileNode folderNode |
	artifact := JcCoreArtifact
			run: nil
			rawData: (Dictionary new
					at: 'fileName' put: 'sample.txt';
					at: 'relativePath' put: 'logs/sample.txt';
					yourself).
	tree := JcCoreArtifactTree artifacts: {artifact}.
	fileNode := tree nodeAtPath: 'logs/sample.txt'.
	folderNode := tree nodeAtPath: 'logs'.
	self assert: artifact isSton not.
	self
		assert: (artifact gtInspectStonActionFor: GtPhlowAction new) class
		equals: GtPhlowNoAction.
	self
		assert: (fileNode gtInspectStonActionFor: GtPhlowAction new) class
		equals: GtPhlowNoAction.
	self
		assert: (folderNode gtInspectStonActionFor: GtPhlowAction new) class
		equals: GtPhlowNoAction.
	^ tree
]

{ #category : #examples }
JcCoreArtifactTreeExamples >> nonStonObjectViews [
	<gtExample>
	| tree fileNode folderNode |
	tree := self nonStonInspectionActions.
	fileNode := tree nodeAtPath: 'logs/sample.txt'.
	folderNode := tree nodeAtPath: 'logs'.
	self
		assert: (fileNode artifact gtStonObjectFor: GtPhlowView empty) class
		equals: GtPhlowEmptyView.
	self
		assert: (fileNode gtStonObjectFor: GtPhlowView empty) class
		equals: GtPhlowEmptyView.
	self
		assert: (folderNode gtStonObjectFor: GtPhlowView empty) class
		equals: GtPhlowEmptyView.
	^ tree
]

{ #category : #examples }
JcCoreArtifactTreeExamples >> runWithNestedArtifacts [
	<gtExample>
	| client run |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci/'.
	client
		responseProvider: [ :url | '{"artifacts":[{"fileName":"a.txt","relativePath":"logs/a.txt"},{"fileName":"b.png","relativePath":"logs/shots/b.png"},{"fileName":"c.png","relativePath":"logs/shots/c.png"},{"fileName":"top.txt","relativePath":"top.txt"}]}' ].
	run := JcCoreRun
			client: client
			jobNames: #('demo')
			rawData: (Dictionary new
					at: 'number' put: 1;
					yourself).
	^ run
]

{ #category : #examples }
JcCoreArtifactTreeExamples >> stonArtifact [
	<gtExample>
	| client run artifact |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci/'.
	client responseProvider: [ :url | '[1, 2, 3]' utf8Encoded ].
	run := JcCoreRun
			client: client
			jobNames: #('demo')
			rawData: (Dictionary new
					at: 'number' put: 1;
					yourself).
	artifact := JcCoreArtifact
			run: run
			rawData: (Dictionary new
					at: 'fileName' put: 'sample.STON';
					at: 'relativePath' put: 'logs/sample.STON';
					yourself).
	self assert: artifact isSton.
	self assert: artifact stonObject equals: #(1 2 3).
	^ artifact
]

{ #category : #examples }
JcCoreArtifactTreeExamples >> stonInspectionActions [
	<gtExample>
	| artifact tree node artifactAction nodeAction |
	artifact := self stonArtifact.
	tree := JcCoreArtifactTree artifacts: {artifact}.
	node := tree nodeAtPath: 'logs/sample.STON'.
	artifactAction := artifact gtInspectStonActionFor: GtPhlowAction new.
	nodeAction := node gtInspectStonActionFor: GtPhlowAction new.
	self assert: artifactAction class equals: GtPhlowButtonAction.
	self assert: nodeAction class equals: GtPhlowButtonAction.
	self assert: node artifact == artifact.
	self assert: node artifact stonObject equals: #(1 2 3).
	^ node
]

{ #category : #examples }
JcCoreArtifactTreeExamples >> stonObjectViews [
	<gtExample>
	| node artifactView nodeView |
	node := self stonInspectionActions.
	artifactView := node artifact gtStonObjectFor: GtPhlowView empty.
	nodeView := node gtStonObjectFor: GtPhlowView empty.
	self assert: artifactView class equals: GtPhlowForwarderView.
	self assert: nodeView class equals: GtPhlowForwarderView.
	self assert: artifactView title equals: 'STON object'.
	self assert: nodeView title equals: 'STON object'.
	self assert: artifactView viewSymbol equals: #gtLiveFor:.
	self assert: nodeView viewSymbol equals: #gtLiveFor:.
	self assert: artifactView object value equals: #(1 2 3).
	self assert: nodeView object value equals: #(1 2 3).
	^ node
]

{ #category : #examples }
JcCoreArtifactTreeExamples >> treeFromPaths [
	<gtExample>
	| tree logs shots |
	tree := self runWithNestedArtifacts artifactTree.
	self assert: (tree roots collect: #name) asArray equals: #('logs' 'top.txt').
	logs := tree nodeAtPath: 'logs'.
	self assert: logs isFolder.
	self
		assert: (logs sortedChildren collect: #name) asArray
		equals: #('shots' 'a.txt').
	shots := tree nodeAtPath: 'logs/shots'.
	self assert: shots fileCount equals: 2.
	self assert: shots path equals: 'logs/shots'.
	self assert: (tree nodeAtPath: 'logs/a.txt') isFolder not.
	self assert: (tree nodeAtPath: 'logs/a.txt') artifact name equals: 'a.txt'.
	self
		assert: (tree nodeAtPath: 'logs/a.txt') url
		equals: 'https://jenkins.example/ci/job/demo/1/artifact/logs/a.txt'.
	^ tree
]
