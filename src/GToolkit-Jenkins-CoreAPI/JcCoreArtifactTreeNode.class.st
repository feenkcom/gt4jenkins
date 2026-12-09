"
{{gtClass:JcCoreArtifactTreeNode}} is a node of a {{gtClass:JcCoreArtifactTree}}. A folder node has no artifact; a file node retains its {{gtClass:JcCoreArtifact}}. Children are keyed by the path segment name.
"
Class {
	#name : #JcCoreArtifactTreeNode,
	#superclass : #Object,
	#instVars : [
		'name',
		'artifact',
		'parent',
		'children'
	],
	#category : #'GToolkit-Jenkins-CoreAPI'
}

{ #category : #accessing }
JcCoreArtifactTreeNode >> artifact [
	^ artifact
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> artifact: aJcCoreArtifact [
	artifact := aJcCoreArtifact
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> childNamed: aString [
	^ self children detect: [ :each | each name = aString ] ifNone: [ nil ]
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> children [
	^ children ifNil: [ children := OrderedCollection new ]
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> descendantArtifacts [
	^ artifact
		ifNil: [ self children flatCollect: [ :each | each descendantArtifacts ] ]
		ifNotNil: [ {artifact} ]
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> ensureChildNamed: aString [
	^ (self childNamed: aString)
		ifNil: [ | child |
			child := JcCoreArtifactTreeNode new
					name: aString;
					parent: self;
					yourself.
			self children add: child.
			child ]
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> fileCount [
	^ self descendantArtifacts size
]

{ #category : #printing }
JcCoreArtifactTreeNode >> gtDisplayOn: aStream [
	aStream nextPutAll: name asString
]

{ #category : #actions }
JcCoreArtifactTreeNode >> gtInspectStonActionFor: anAction [
	<gtAction>
	(artifact notNil and: [ artifact isSton ]) ifFalse: [ ^ anAction empty ].
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		tooltip: 'Inspect STON';
		action: [ :button | button phlow spawnObject: artifact stonObject ]
]

{ #category : #views }
JcCoreArtifactTreeNode >> gtStonObjectFor: aView [
	<gtView>
	(artifact notNil and: [ artifact isSton ]) ifFalse: [ ^ aView empty ].
	^ aView forward
		title: 'STON object';
		question: 'What live view does the deserialized STON object provide?';
		priority: 20;
		object: [ artifact stonObject ];
		view: #gtLiveFor:
]

{ #category : #testing }
JcCoreArtifactTreeNode >> isFolder [
	^ artifact isNil
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> name [
	^ name
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> name: aString [
	name := aString
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> parent [
	^ parent
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> parent: aNode [
	parent := aNode
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> path [
	^ parent
		ifNil: [ name ]
		ifNotNil: [ parent path isEmpty ifTrue: [ name ] ifFalse: [ parent path , '/' , name ] ]
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> sortedChildren [
	^ self children
		sorted: [ :a :b | a isFolder = b isFolder ifTrue: [ a name <= b name ] ifFalse: [ a isFolder ] ]
]

{ #category : #accessing }
JcCoreArtifactTreeNode >> url [
	^ artifact ifNil: [ '' ] ifNotNil: [ :each | each url ifNil: [ '' ] ]
]
