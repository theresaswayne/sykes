// @File(label = "Choose input folder:", style = "directory") myDir
// @Integer(label = "Channel to count spots:", value = 2) countChannel

// Finds maxima in each frame of a stack (using a single channel of multichannel input)

run("Clear Results");
close("*");
roiManager("reset");
run("Set Measurements...", "centroid stack display redirect=None decimal=2");
setBatchMode(true);

list = getFileList(myDir);
list = Array.sort(list);

for (i = 0; i < list.length; i++) {
	if (endsWith(list[i], ".tif")) {
		
		open(list[i]);
		title = list[i];
		dotIndex = lastIndexOf(title, ".");
		filename = substring(title, 0, dotIndex);
		
		Stack.getDimensions(width, height, ch, slices, frames);
		print("The stack", filename,"has", slices, "slices and",frames,"frames");
		// check for slices/frames being mixed up
		if (frames == 1 && slices != 1) {
			Stack.setDimensions(ch, frames, slices);
		}
		Stack.getDimensions(width, height, ch, slices, frames);
		print("The stack", filename,"now has", slices, "slices and",frames,"frames");
		
		run("Duplicate...", "duplicate channels="+countChannel);
		//run("Gaussian Blur...", "sigma=2 stack");
		
		resultsCount = nResults;
		
		for (j = 1; j <= frames; j++) {
			oldResultsCount = nResults;
			print("Starting with", oldResultsCount, "cells before measuring frame",j);
			Stack.setFrame(j);
			run("Find Maxima...", "prominence=10000 output=[Point Selection]");
			roiManager("Add");
			roiCount = roiManager("count");
			roiManager("select", roiCount-1); // last ROI because the indices start at 0; need to select this otherwise you get all
			roiManager("Measure");
			newResultsCount = nResults;
			addedResults = newResultsCount - oldResultsCount;
			print("Added", addedResults, "cells");
			
			
			roiManager("deselect");
			run("Select None");
		}

		roiCount = roiManager("count");
		print("Saving", roiCount, "ROIs");
		roiName = filename + "_points.zip";
		roiManager("save", myDir+File.separator+roiName);
		
		saveAs("results",myDir+File.separator+filename+"_Results.csv");
		
		run("Clear Results");
		close("*");
		roiManager("reset");

	}
}
setBatchMode(false);