"
I am a commit that the release of Glamorous Toolkit found as new in one of its repositories. I am read from `gt-releaser/newcommits.json`, a build artifact of the {{gtClass:JcCoreRun}}. Unlike {{gtClass:JcCoreCommit}} from the change sets of Jenkins, I come with my repository, my URL, and the diffs of my files, so no other service is asked.
"
Class {
	#name : #JcCoreReleaseCommit,
	#superclass : #JcCoreCommit,
	#category : #'GToolkit-Jenkins-CoreAPI'
}

{ #category : #accessing }
JcCoreReleaseCommit >> authorName [
	^ rawData at: 'author' ifAbsent: [ '' ]
]

{ #category : #accessing }
JcCoreReleaseCommit >> commitId [
	^ rawData at: 'id' ifAbsent: [ '' ]
]

{ #category : #accessing }
JcCoreReleaseCommit >> message [
	^ rawData at: 'message' ifAbsent: [ '' ]
]

{ #category : #accessing }
JcCoreReleaseCommit >> patchForPath: aString [
	"The diff comes with the commit. Binary files have none, long ones are cut."

	^ (rawData at: 'files' ifAbsent: [ #() ])
		detect: [ :each | (each at: 'path' ifAbsent: [ nil ]) = aString ]
		ifFound: [ :each | 
			(each at: 'patch' ifAbsent: [ nil ])
				ifNotNil: [ :patch | 
					(each at: 'patchTruncated' ifAbsent: [ false ])
						ifTrue: [ patch , String lf , '... the patch is truncated' ]
						ifFalse: [ patch ] ] ]
		ifNone: [ nil ]
]

{ #category : #accessing }
JcCoreReleaseCommit >> paths [
	"The files in the shape of the change sets of Jenkins"

	^ (rawData at: 'files' ifAbsent: [ #() ])
		collect: [ :each | 
			Dictionary new
				at: 'file' put: (each at: 'path' ifAbsent: [ '' ]);
				at: 'editType' put: (each at: 'editType' ifAbsent: [ '' ]);
				yourself ]
		as: Array
]

{ #category : #accessing }
JcCoreReleaseCommit >> timestamp [
	^ (rawData at: 'date' ifAbsent: [ nil ])
		ifNotNil: [ :string | [ DateAndTime fromString: string ] on: Error do: [ :error | nil ] ]
]

{ #category : #accessing }
JcCoreReleaseCommit >> webUrl [
	^ rawData at: 'url' ifAbsent: [ super webUrl ]
]
