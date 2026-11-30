"
I am a file changed by a {{gtClass:JcCoreCommit}}. Jenkins only reports the path and the edit type, so I get the diff lazily from the commit, which asks the hosting service (GitHub) for it.
"
Class {
	#name : #JcCoreCommitFile,
	#superclass : #Object,
	#traits : 'TJcCoreWebResource',
	#classTraits : 'TJcCoreWebResource classTrait',
	#instVars : [
		'commit',
		'rawData'
	],
	#category : #'GToolkit-Jenkins-CoreAPI'
}

{ #category : #'instance creation' }
JcCoreCommitFile class >> commit: aCommit rawData: aDictionary [
	^ self new commit: aCommit rawData: aDictionary
]

{ #category : #accessing }
JcCoreCommitFile >> commit [
	^ commit
]

{ #category : #initialization }
JcCoreCommitFile >> commit: aCommit rawData: aDictionary [
	commit := aCommit.
	rawData := aDictionary
]

{ #category : #accessing }
JcCoreCommitFile >> editType [
	^ rawData at: 'editType' ifAbsent: [ '' ]
]

{ #category : #views }
JcCoreCommitFile >> gtDiffFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Diff';
		priority: 5;
		aptitude: BrGlamorousCodeEditorAptitude;
		text: [ self patchText ]
]

{ #category : #printing }
JcCoreCommitFile >> gtDisplayOn: aStream [
	aStream
		nextPutAll: self editType;
		nextPutAll: ' ';
		nextPutAll: self path
]

{ #category : #views }
JcCoreCommitFile >> gtRawDataFor: aView [
	<gtView>
	^ aView forward
		title: 'Raw data';
		priority: 90;
		object: [ rawData ];
		view: #gtItemsFor:
]

{ #category : #accessing }
JcCoreCommitFile >> patch [
	"The unified diff of this file, or nil if it is not available."

	^ commit patchForPath: self path
]

{ #category : #accessing }
JcCoreCommitFile >> patchText [
	| text position |
	self patch isEmptyOrNil
		ifTrue: [ ^ 'No diff available (not a GitHub repository, binary or too large file, or the service did not answer).'
				asRopedText ].
	text := self patch asRopedText.
	position := 1.
	self patch lines
		do: [ :line | 
			| color |
			color := (line beginsWith: '@@')
					ifTrue: [ Color blue ]
					ifFalse: [ (line beginsWith: '+')
							ifTrue: [ Color
									r: 0
									g: 0.5
									b: 0 ]
							ifFalse: [ (line beginsWith: '-') ifTrue: [ Color red muchDarker ] ] ].
			(color notNil and: [ line notEmpty ])
				ifTrue: [ (text from: position to: position + line size - 1) foreground: color ].
			position := position + line size + 1 ].
	^ text
]

{ #category : #accessing }
JcCoreCommitFile >> path [
	^ rawData at: 'file' ifAbsent: [ '' ]
]

{ #category : #accessing }
JcCoreCommitFile >> rawData [
	^ rawData
]

{ #category : #accessing }
JcCoreCommitFile >> webUrl [
	^ commit webUrl
]
