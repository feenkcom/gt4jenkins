"
{{gtClass:JcCoreArtifactTree}} organizes the {{gtClass:JcCoreArtifact}} objects of a {{gtClass:JcCoreRun}} into a hierarchy by splitting artifact paths on `/`. Its roots are the top-level {{gtClass:JcCoreArtifactTreeNode}} objects.
"
Class {
	#name : #JcCoreArtifactTree,
	#superclass : #Object,
	#instVars : [
		'root'
	],
	#category : #'GToolkit-Jenkins-CoreAPI'
}

{ #category : #'instance creation' }
JcCoreArtifactTree class >> artifacts: aCollection [
	^ self new
		addAll: aCollection;
		yourself
]

{ #category : #adding }
JcCoreArtifactTree >> addAll: aCollection [
	aCollection do: [ :each | self addArtifact: each ]
]

{ #category : #adding }
JcCoreArtifactTree >> addArtifact: aJcCoreArtifact [
	| node segments |
	segments := aJcCoreArtifact pathSegments.
	segments isEmpty ifTrue: [ segments := {aJcCoreArtifact name} ].
	node := self root.
	segments do: [ :each | node := node ensureChildNamed: each ].
	node artifact: aJcCoreArtifact.
	^ node
]

{ #category : #accessing }
JcCoreArtifactTree >> nodeAtPath: aString [
	| node |
	node := self root.
	(aString findTokens: '/')
		do: [ :each | 
			node := node childNamed: each.
			node ifNil: [ ^ nil ] ].
	^ node
]

{ #category : #accessing }
JcCoreArtifactTree >> root [
	^ root
		ifNil: [ root := JcCoreArtifactTreeNode new
					name: '';
					yourself ]
]

{ #category : #accessing }
JcCoreArtifactTree >> roots [
	^ self root sortedChildren
]
