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
