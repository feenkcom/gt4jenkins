"
{{gtClass:JcCoreClient}} reads Jenkins core's Remote Access API. Configure the controller URL with {{gtMethod:JcCoreClient>>#baseUrl:}} and optionally a username and API token with {{gtMethod:JcCoreClient>>#username:token:}}. The client preserves controller context paths and builds JSON API URLs from path segments.
"
Class {
	#name : #JcCoreClient,
	#superclass : #Object,
	#traits : 'TJcCoreWebResource',
	#classTraits : 'TJcCoreWebResource classTrait',
	#instVars : [
		'baseUrl',
		'httpClient',
		'responseProvider',
		'jobs'
	],
	#category : #'GToolkit-Jenkins-CoreAPI'
}

{ #category : #accessing }
JcCoreClient >> baseUrl [
	^ baseUrl
]

{ #category : #accessing }
JcCoreClient >> baseUrl: aString [
	| parsedUrl |
	parsedUrl := ZnUrl fromString: aString.
	((#(http https) includes: parsedUrl scheme)
		and: [ parsedUrl host notNil
				and: [ parsedUrl hasQuery not and: [ parsedUrl fragment isNil ] ] ])
		ifFalse: [ self
				error: 'Expected a Jenkins HTTP(S) controller URL without a query or fragment' ].
	baseUrl := parsedUrl.
	jobs := nil
]

{ #category : #accessing }
JcCoreClient >> downloadAtPathSegments: pathSegments to: aFileReference [
	| url wasStreaming |
	baseUrl ifNil: [ self error: 'Set the Jenkins controller URL first' ].
	url := baseUrl copy.
	pathSegments do: [ :segment | url addPathSegment: segment asString ].
	wasStreaming := httpClient streaming.
	[ [ httpClient url: url.
	(httpClient downloadTo: aFileReference)
		ifFalse: [ self error: 'Could not download Jenkins artifacts' ] ]
		on: Error
		do: [ :error | 
			[ httpClient entity ifNotNil: [ :entity | entity close ] ]
				on: Error
				do: [ :cleanupError |  ].
			[ httpClient close ] on: Error do: [ :cleanupError |  ].
			error pass ] ] ensure: [ httpClient streaming: wasStreaming ].
	^ aFileReference
]

{ #category : #accessing }
JcCoreClient >> getAtPathSegments: pathSegments [
	| url |
	baseUrl ifNil: [ self error: 'Set the Jenkins controller URL first' ].
	url := baseUrl copy.
	pathSegments do: [ :segment | url addPathSegment: segment asString ].
	^ responseProvider
		ifNil: [ httpClient get: url asString ]
		ifNotNil: [ responseProvider value: url ]
]

{ #category : #requests }
JcCoreClient >> getExternalJsonAtUrl: aString [
	"Read JSON from another service, such as GitHub. Jenkins credentials are not sent."

	| json |
	json := responseProvider
			ifNil: [ ZnClient new
					enforceHttpSuccess: true;
					accept: 'application/vnd.github+json';
					maximumEntitySize: 32 * 1024 * 1024;
					get: aString ]
			ifNotNil: [ responseProvider value: aString asZnUrl ].
	^ NeoJSONReader fromString: json
]

{ #category : #accessing }
JcCoreClient >> getJsonAtPathSegments: pathSegments [
	| url json |
	baseUrl ifNil: [ self error: 'Set the Jenkins controller URL first' ].
	url := baseUrl copy.
	pathSegments do: [ :segment | url addPathSegment: segment asString ].
	json := responseProvider
			ifNil: [ httpClient get: url asString ]
			ifNotNil: [ responseProvider value: url ].
	^ NeoJSONReader fromString: json
]

{ #category : #accessing }
JcCoreClient >> getJsonAtPathSegments: pathSegments query: queryParameters [
	| url json |
	baseUrl ifNil: [ self error: 'Set the Jenkins controller URL first' ].
	url := baseUrl copy.
	pathSegments do: [ :segment | url addPathSegment: segment asString ].
	queryParameters keysAndValuesDo: [ :key :value | url queryAt: key put: value ].
	json := responseProvider
			ifNil: [ httpClient get: url asString ]
			ifNotNil: [ responseProvider value: url ].
	^ NeoJSONReader fromString: json
]

{ #category : #requests }
JcCoreClient >> getJsonAtPathSegments: pathSegments tree: aTree [
	| url json |
	url := self urlForPathSegments: pathSegments tree: aTree.
	json := responseProvider
			ifNil: [ httpClient get: url asString ]
			ifNotNil: [ responseProvider value: url ].
	^ NeoJSONReader fromString: json
]

{ #category : #requests }
JcCoreClient >> getProgressiveTextAtPathSegments: pathSegments start: anOffset [
	| url text next |
	baseUrl ifNil: [ self error: 'Set the Jenkins controller URL first' ].
	url := baseUrl copy.
	pathSegments do: [ :segment | url addPathSegment: segment asString ].
	url queryAt: 'start' put: anOffset.
	responseProvider
		ifNil: [ text := httpClient get: url asString.
			next := httpClient response headers at: 'X-Text-Size' ifAbsent: [ nil ].
			next := next ifNotNil: [ next asInteger ] ]
		ifNotNil: [ text := responseProvider value: url ].
	text := text ifNil: [ '' ].
	^ text -> (next ifNil: [ anOffset + text utf8Encoded size ])
]

{ #category : #'gt - views' }
JcCoreClient >> gtJobsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Jobs';
		question: 'Which jobs are available on this Jenkins controller?';
		priority: 20;
		items: [ self jobs ];
		column: 'Name' text: [ :job | job name ];
		column: 'Full name' text: [ :job | job fullName ifNil: [ job name ] ];
		actionButtonIcon: BrGlamorousVectorIcons refresh
			id: #'jenkins--update-jobs'
			tooltip: 'Update jobs list from the server'
			action: [ :aButton :aTab | 
				self refreshJobs.
				aTab phlow fireViewUpdateWish ]	"children: [ :each | each jobs ];"
]

{ #category : #initialization }
JcCoreClient >> initialize [
	super initialize.
	httpClient := ZnClient new.
	httpClient enforceHttpSuccess: true.
	httpClient maximumEntitySize: 32 * 1024 * 1024
]

{ #category : #jobs }
JcCoreClient >> jobAtNames: jobNames [
	| response |
	jobNames ifEmpty: [ self error: 'A job path needs at least one name' ].
	response := self
			getJsonAtPathSegments: (self jobPathSegmentsForNames: jobNames)
			tree: 'name,fullName,url'.
	^ JcCoreJob
		client: self
		names: jobNames
		rawData: response
]

{ #category : #urls }
JcCoreClient >> jobAtUrl: aJobUrl [
	^ self jobAtNames: (self parseJenkinsUrl: aJobUrl) first
]

{ #category : #urls }
JcCoreClient >> jobPathSegmentsForNames: jobNames [
	| segments |
	segments := OrderedCollection new.
	jobNames
		do: [ :name | 
			segments
				add: 'job';
				add: name asString ].
	^ segments
]

{ #category : #jobs }
JcCoreClient >> jobs [
	^ jobs ifNil: [ self refreshJobs ]
]

{ #category : #urls }
JcCoreClient >> objectAtUrl: aUrl [
	| parsed job rest |
	parsed := self parseJenkinsUrl: aUrl.
	job := self jobAtNames: parsed first.
	rest := parsed second.
	^ (rest notEmpty and: [ JcCoreJob isRunIdentifier: rest first ])
		ifTrue: [ job runAt: rest first ]
		ifFalse: [ job ]
]

{ #category : #urls }
JcCoreClient >> parseJenkinsUrl: aUrlString [
	| parsedUrl controllerSegments urlSegments remaining names |
	baseUrl ifNil: [ self error: 'Set the Jenkins controller URL first' ].
	parsedUrl := ZnUrl fromString: aUrlString.
	(parsedUrl scheme = baseUrl scheme
		and: [ parsedUrl host notNil
				and: [ parsedUrl host asLowercase = baseUrl host asLowercase
						and: [ parsedUrl portOrDefault = baseUrl portOrDefault ] ] ])
		ifFalse: [ self error: 'Job URL must belong to the configured Jenkins controller' ].
	controllerSegments := baseUrl pathSegments asArray.
	(controllerSegments notEmpty and: [ controllerSegments last = $/ ])
		ifTrue: [ controllerSegments := controllerSegments allButLast ].
	urlSegments := parsedUrl pathSegments asArray.
	(urlSegments notEmpty and: [ urlSegments last = $/ ])
		ifTrue: [ urlSegments := urlSegments allButLast ].
	(urlSegments size >= controllerSegments size
		and: [ (urlSegments first: controllerSegments size) = controllerSegments ])
		ifFalse: [ self error: 'Job URL is outside the Jenkins controller context path' ].
	remaining := urlSegments allButFirst: controllerSegments size.
	names := OrderedCollection new.
	[ remaining size >= 2 and: [ #('job' 'view') includes: remaining first ] ]
		whileTrue: [ remaining first = 'job'
				ifTrue: [ (remaining second isString and: [ remaining second isEmpty not ])
						ifFalse: [ self error: 'Expected a Jenkins job URL with job/name segments' ].
					names add: remaining second ].
			remaining := remaining allButFirst: 2 ].
	names isEmpty
		ifTrue: [ self error: 'Expected a Jenkins job URL with job/name segments' ].
	^ {names asArray.
		remaining}
]

{ #category : #jobs }
JcCoreClient >> refreshJobs [
	| response freshJobs |
	response := self getJsonAtPathSegments: #() tree: 'jobs[name,fullName,url]'.
	freshJobs := (response at: 'jobs' ifAbsent: [ #() ])
			collect: [ :job | 
				JcCoreJob
					client: self
					names: {job at: 'name'}
					rawData: job ].
	jobs := freshJobs.
	^ jobs
]

{ #category : #testing }
JcCoreClient >> responseProvider: aBlock [
	responseProvider := aBlock.
	jobs := nil
]

{ #category : #urls }
JcCoreClient >> urlForPathSegments: pathSegments tree: aTree [
	| url |
	baseUrl ifNil: [ self error: 'Set the Jenkins controller URL first' ].
	url := baseUrl copy.
	pathSegments do: [ :segment | url addPathSegment: segment asString ].
	url addPathSegment: 'api'.
	url addPathSegment: 'json'.
	aTree ifNotNil: [ url queryAt: 'tree' put: aTree ].
	^ url
]

{ #category : #authentication }
JcCoreClient >> username: aUsername token: aToken [
	httpClient username: aUsername password: aToken.
	jobs := nil
]

{ #category : #urls }
JcCoreClient >> webUrl [
	^ baseUrl ifNotNil: [ baseUrl asString ]
]

{ #category : #urls }
JcCoreClient >> webUrlForPathSegments: pathSegments [
	| url |
	baseUrl ifNil: [ self error: 'Set the Jenkins controller URL first' ].
	url := baseUrl copy.
	pathSegments do: [ :segment | url addPathSegment: segment asString ].
	^ url asString , '/'
]
