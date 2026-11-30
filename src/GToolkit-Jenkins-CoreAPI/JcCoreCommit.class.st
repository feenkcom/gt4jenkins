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
		'rawData'
	],
	#category : #'GToolkit-Jenkins-CoreAPI'
}

{ #category : #'instance creation' }
JcCoreCommit class >> run: aRun rawData: aDictionary [
	^ self new run: aRun rawData: aDictionary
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

{ #category : #printing }
JcCoreCommit >> gtDisplayOn: aStream [
	aStream
		nextPutAll: self shortId;
		nextPutAll: ' ';
		nextPutAll: self summary
]

{ #category : #views }
JcCoreCommit >> gtPathsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Files';
		priority: 10;
		items: [ self paths ];
		column: 'Change'
			text: [ :each | each at: 'editType' ifAbsent: [ '' ] ]
			width: 80;
		column: 'File' text: [ :each | each at: 'file' ifAbsent: [ '' ] ]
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
JcCoreCommit >> paths [
	^ (rawData at: 'paths' ifAbsent: [ #() ]) asArray
]

{ #category : #accessing }
JcCoreCommit >> rawData [
	^ rawData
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
	^ run webUrl , 'changes'
]
