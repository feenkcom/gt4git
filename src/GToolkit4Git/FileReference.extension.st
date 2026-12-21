Extension { #name : #FileReference }

{ #category : #'*GToolkit4Git' }
FileReference >> gtDeleteAllWithRetries [
	| anAttempt |
	anAttempt := 0.
	[ self exists ifTrue: [ self deleteAll ] ]
		on: Error
		do: [ :anException | 
			(anAttempt := anAttempt + 1) < 20
				ifTrue: [ 250 milliseconds wait.
					anException retry ]
				ifFalse: [ anException pass ] ]
]
