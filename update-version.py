import re
import fileinput
import sys


file = 'PlivoVoiceKit.podspec.bak'
with open(file, "r") as searchfile:
	for string in searchfile:
		if 's.version' in string:
			print(string)
			new_version = re.sub('\d+(?!.*\d)', lambda x: str(int(x.group(0)) + 1), string)
			print(new_version)
			for string in fileinput.input(file, inplace=1):
				if 's.version' in string:
					string = string.replace(string,new_version)
				sys.stdout.write(string)
