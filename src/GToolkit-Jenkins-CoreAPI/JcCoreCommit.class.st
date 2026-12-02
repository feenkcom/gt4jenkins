"
I am a commit that Jenkins recorded as new in a {{gtClass:JcCoreRun}}, read from the `changeSets` of the run. I wrap the raw change set item.
"
Class {
	#name : #JcCoreCommit,
	#superclass : #Object,
	#traits : 'TJcCoreWebResource',
	#classTraits : 'TJcCoreWebResource classTrait',
	#instVars : [
		'run',
		'rawData',
		'repositoryUrl',
		'files',
		'diffs'
	],
	#category : #'GToolkit-Jenkins-CoreAPI'
}

{ #category : #'instance creation' }
JcCoreCommit class >> run: aRun rawData: aDictionary [
	^ self new run: aRun rawData: aDictionary
]

{ #category : #'instance creation' }
JcCoreCommit class >> run: aRun rawData: aDictionary repositoryUrl: aString [
	^ (self run: aRun rawData: aDictionary)
		repositoryUrl: aString;
		yourself
]

{ #category : #accessing }
JcCoreCommit >> authorName [
	^ (rawData at: 'author' ifAbsent: [ nil ])
		ifNil: [ '' ]
		ifNotNil: [ :author | author at: 'fullName' ifAbsent: [ '' ] ]
]

{ #category : #accessing }
JcCoreCommit >> commitId [
	^ rawData at: 'commitId' ifAbsent: [ '' ]
]

{ #category : #accessing }
JcCoreCommit >> files [
	^ files
		ifNil: [ files := self paths
					collect: [ :each | JcCoreCommitFile commit: self rawData: each ] ]
]

{ #category : #printing }
JcCoreCommit >> gtDisplayOn: aStream [
	aStream
		nextPutAll: self shortId;
		nextPutAll: ' ';
		nextPutAll: self summary
]

{ #category : #views }
JcCoreCommit >> gtMessageFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Message';
		priority: 20;
		glamorousRegularFont;
		text: [ self message asRopedText ]
]

{ #category : #views }
JcCoreCommit >> gtPathsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Files';
		priority: 10;
		items: [ self files ];
		column: 'Change'
			text: [ :each | each editType ]
			width: 80;
		column: 'File' text: [ :each | each path ]
]

{ #category : #views }
JcCoreCommit >> gtRawDataFor: aView [
	<gtView>
	^ aView forward
		title: 'Raw data';
		priority: 90;
		object: [ rawData ];
		view: #gtItemsFor:
]

{ #category : #accessing }
JcCoreCommit >> message [
	^ rawData at: 'msg' ifAbsent: [ '' ]
]

{ #category : #accessing }
JcCoreCommit >> patchForPath: aString [
	^ (diffs ifNil: [ self refreshDiffs ]) at: aString ifAbsent: [ nil ]
]

{ #category : #accessing }
JcCoreCommit >> paths [
	^ (rawData at: 'paths' ifAbsent: [ #() ]) asArray
]

{ #category : #accessing }
JcCoreCommit >> rawData [
	^ rawData
]

{ #category : #accessing }
JcCoreCommit >> refreshDiffs [
	| json |
	diffs := Dictionary new.
	(repositoryUrl notNil and: [ repositoryUrl includesSubstring: 'github.com' ])
		ifFalse: [ ^ diffs ].
	json := [ run client
			getExternalJsonAtUrl: 'https://api.github.com/repos/' , self repositoryName , '/commits/'
					, self commitId ] on: Error do: [ :error | nil ].
	json ifNil: [ ^ diffs ].
	(json at: 'files' ifAbsent: [ #() ])
		do: [ :each | diffs at: (each at: 'filename') put: (each at: 'patch' ifAbsent: [ nil ]) ].
	^ diffs
]

{ #category : #accessing }
JcCoreCommit >> repositoryName [
	| path |
	repositoryUrl isEmptyOrNil ifTrue: [ ^ '' ].
	path := (repositoryUrl includesSubstring: '://')
			ifTrue: [ ((repositoryUrl copyAfter: $:) allButFirst: 2) copyAfter: $/ ]
			ifFalse: [ repositoryUrl copyAfter: $: ].
	^ (path endsWith: '.git') ifTrue: [ path allButLast: 4 ] ifFalse: [ path ]
]

{ #category : #accessing }
JcCoreCommit >> repositoryUrl [
	^ repositoryUrl
]

{ #category : #accessing }
JcCoreCommit >> repositoryUrl: aString [
	repositoryUrl := aString
]

{ #category : #accessing }
JcCoreCommit >> run [
	^ run
]

{ #category : #initialization }
JcCoreCommit >> run: aRun rawData: aDictionary [
	run := aRun.
	rawData := aDictionary
]

{ #category : #accessing }
JcCoreCommit >> shortId [
	^ self commitId first: (self commitId size min: 8)
]

{ #category : #accessing }
JcCoreCommit >> summary [
	^ self message lines ifEmpty: [ '' ] ifNotEmpty: [ :lines | lines first ]
]

{ #category : #accessing }
JcCoreCommit >> timestamp [
	^ (rawData at: 'timestamp' ifAbsent: [ nil ])
		ifNotNil: [ :milliseconds | DateAndTime fromUnixTime: milliseconds // 1000 ]
]

{ #category : #accessing }
JcCoreCommit >> webUrl [
	^ (repositoryUrl notNil and: [ repositoryUrl includesSubstring: 'github.com' ])
		ifTrue: [ 'https://github.com/' , self repositoryName , '/commit/' , self commitId ]
		ifFalse: [ run webUrl , 'changes' ]
]
